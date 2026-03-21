import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/providers.dart';
import '../elements/domain/element.dart';
import '../grids/domain/grid_line.dart';
import '../inspections/domain/inspection.dart';
import '../levels/domain/level.dart';
import '../materials/domain/material.dart';
import '../nodes/domain/node.dart';
import '../sections/domain/section.dart';
import '../levels/presentation/active_level_provider.dart';
import 'smod_paths.dart';

Future<bool> importSmod({required String projectId, required WidgetRef ref}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['smod'],
    withData: true,
  );

  if (result == null || result.files.isEmpty) return false;

  final file = result.files.single;
  final bytes = file.bytes ?? (file.path != null ? await File(file.path!).readAsBytes() : null);
  if (bytes == null) return false;

  final archive = ZipDecoder().decodeBytes(bytes);

  ArchiveFile? findArchiveFile(String name) {
    for (final entry in archive.files) {
      if (entry.name == name) return entry;
    }
    return null;
  }

  Map<String, dynamic>? readObject(String name) {
    final entry = findArchiveFile(name);
    if (entry == null) return null;
    final content = utf8.decode(entry.content as List<int>);
    final decoded = jsonDecode(content);
    return decoded is Map ? decoded.cast<String, dynamic>() : null;
  }

  List<Map<String, dynamic>> readList(String name) {
    final entry = findArchiveFile(name);
    if (entry == null) return <Map<String, dynamic>>[];
    final content = utf8.decode(entry.content as List<int>);
    final list = jsonDecode(content);
    if (list is List) {
      return list.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    return <Map<String, dynamic>>[];
  }

  final manifest = readObject('manifest.json');
  final projectJson = readObject('project.json');
  if (manifest == null || projectJson == null) return false;
  if (manifest['format'] != 'SMOD') return false;
  final formatVersion = manifest['format_version'] as String?;
  if (formatVersion == null || !formatVersion.startsWith('1.')) return false;

  final levels = readList('levels.json');
  final grids = readList('grids.json');
  final materials = readList('materials.json');
  final sections = readList('sections.json');
  final nodes = readList('nodes.json');
  final elements = readList('elements.json');
  final inspections = readList('inspections.json');

  final projectRepo = ref.read(projectRepositoryProvider);
  final existingProject = await projectRepo.getById(projectId);
  if (existingProject == null) return false;

  final db = ref.read(appDatabaseProvider);
  await db.clearProjectData(projectId);

  final attachmentsDir = await projectAttachmentsDirectory(projectId);
  if (await attachmentsDir.exists()) {
    await attachmentsDir.delete(recursive: true);
  }
  await attachmentsDir.create(recursive: true);

  for (final l in levels) {
    final level = Level(
      id: l['id'] as String,
      name: l['name'] as String? ?? 'Level',
      elevation: (l['elevation'] as num?)?.toDouble() ?? 0.0,
      sortOrder: (l['sort_order'] as num?)?.toInt() ?? 0,
    );
    await ref.read(levelRepositoryProvider).create(level, projectId);
  }

  for (final g in grids) {
    final axis = (g['axis_type'] as String?) ?? 'horizontal';
    final line = GridLine(
      id: g['id'] as String,
      axisType: axis == 'vertical' ? GridAxisType.vertical : GridAxisType.horizontal,
      label: g['label'] as String? ?? '',
      position: (g['position'] as num?)?.toDouble() ?? 0.0,
      levelId: g['level_id'] as String?,
    );
    await ref.read(gridRepositoryProvider).create(line, projectId);
  }

  for (final m in materials) {
    final material = Material(
      id: m['id'] as String,
      name: m['name'] as String? ?? 'Material',
      type: m['type'] as String? ?? 'Concrete',
      grade: m['grade'] as String?,
    );
    await ref.read(materialRepositoryProvider).create(material, projectId);
  }

  for (final s in sections) {
    final section = Section(
      id: s['id'] as String,
      name: s['name'] as String? ?? 'Section',
      category: s['category'] as String? ?? 'beam',
      materialId: s['material_id'] as String? ?? '',
      width: (s['width'] as num?)?.toDouble(),
      depth: (s['depth'] as num?)?.toDouble(),
      sectionSource: s['section_source'] as String? ?? 'user_defined',
      shapeType: s['shape_type'] as String? ?? 'rectangular',
      metadata: (s['metadata'] as Map?)?.cast<String, dynamic>(),
    );
    if (section.materialId.isNotEmpty) {
      await ref.read(sectionRepositoryProvider).create(section, projectId);
    }
  }

  for (final n in nodes) {
    final node = Node(
      id: n['id'] as String,
      levelId: n['level_id'] as String,
      x: (n['x'] as num?)?.toDouble() ?? 0.0,
      y: (n['y'] as num?)?.toDouble() ?? 0.0,
    );
    await ref.read(nodeRepositoryProvider).create(node, projectId);
  }

  for (final e in elements) {
    final typeValue = (e['type'] as String?) ?? 'beam';
    final elementType = switch (typeValue) {
      'column' => ElementType.column,
      'wall' => ElementType.wall,
      'brace' => ElementType.brace,
      'footing' => ElementType.footing,
      _ => ElementType.beam,
    };
    final element = Element(
      id: e['id'] as String,
      levelId: e['level_id'] as String,
      type: elementType,
      startNodeId: e['start_node_id'] as String,
      endNodeId: e['end_node_id'] as String,
      tag: e['tag'] as String?,
      remarks: e['remarks'] as String?,
      section: e['section'] as String?,
      material: e['material'] as String?,
      width: (e['width'] as num?)?.toDouble(),
      height: (e['height'] as num?)?.toDouble(),
      thickness: (e['thickness'] as num?)?.toDouble(),
      betaAngle: (e['beta_angle'] as num?)?.toDouble(),
    );
    await ref.read(elementRepositoryProvider).create(element, projectId);
  }

  for (final i in inspections) {
    final relativePhotoPath = i['photo_path'] as String?;
    String? localPhotoPath;
    if (relativePhotoPath != null && relativePhotoPath.isNotEmpty) {
      final archiveEntry = findArchiveFile(relativePhotoPath);
      if (archiveEntry != null) {
        final destination = File(p.join(attachmentsDir.path, relativePhotoPath.replaceFirst('attachments/', '')));
        await destination.parent.create(recursive: true);
        await destination.writeAsBytes((archiveEntry.content as List<int>), flush: true);
        localPhotoPath = destination.path;
      }
    }

    final inspection = Inspection(
      id: i['id'] as String,
      elementId: i['element_id'] as String,
      condition: i['condition'] as String? ?? '',
      severity: i['severity'] as String? ?? '',
      notes: i['notes'] as String? ?? '',
      photoPath: localPhotoPath,
    );
    await ref.read(inspectionRepositoryProvider).upsert(inspection, projectId);
  }

  final importedCreatedAt = DateTime.tryParse(projectJson['created_at'] as String? ?? '');
  final importedUpdatedAt = DateTime.tryParse(projectJson['updated_at'] as String? ?? '');
  final importedActiveLevelId = projectJson['active_level_id'] as String?;
  final validActiveLevelId = levels.any((l) => l['id'] == importedActiveLevelId)
      ? importedActiveLevelId
      : (levels.isNotEmpty ? levels.first['id'] as String : null);

  final updatedProject = existingProject.copyWith(
    name: (projectJson['name'] as String?) ?? existingProject.name,
    location: projectJson['location'] as String?,
    client: projectJson['client'] as String?,
    structureType: projectJson['structure_type'] as String?,
    units: (projectJson['units'] as String?) ?? existingProject.units,
    createdAt: importedCreatedAt ?? existingProject.createdAt,
    updatedAt: importedUpdatedAt ?? DateTime.now(),
    activeLevelId: validActiveLevelId,
  );
  await projectRepo.update(updatedProject);
  ref.read(activeLevelIdProvider(projectId).notifier).state = validActiveLevelId;

  return true;
}
