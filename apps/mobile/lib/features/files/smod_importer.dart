import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../elements/domain/element.dart';
import '../grids/domain/grid_line.dart';
import '../levels/domain/level.dart';
import '../materials/domain/material.dart';
import '../nodes/domain/node.dart';
import '../sections/domain/section.dart';
import '../../core/providers.dart';
import '../inspections/domain/inspection.dart';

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

  List<Map<String, dynamic>> readList(String name) {
    final file = archive.files.firstWhere((f) => f.name == name, orElse: () => ArchiveFile.noCompress('', 0, []));
    if (file.name.isEmpty) return <Map<String, dynamic>>[];
    final content = utf8.decode(file.content as List<int>);
    final list = jsonDecode(content);
    if (list is List) {
      return list.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    return <Map<String, dynamic>>[];
  }

  final levels = readList('levels.json');
  final grids = readList('grids.json');
  final materials = readList('materials.json');
  final sections = readList('sections.json');
  final nodes = readList('nodes.json');
  final elements = readList('elements.json');
  final inspections = readList('inspections.json');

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
    );
    await ref.read(elementRepositoryProvider).create(element, projectId);
  }

  for (final i in inspections) {
    final inspection = Inspection(
      id: i['id'] as String,
      elementId: i['element_id'] as String,
      condition: i['condition'] as String? ?? '',
      severity: i['severity'] as String? ?? '',
      notes: i['notes'] as String? ?? '',
      photoPath: i['photo_path'] as String?,
    );
    await ref.read(inspectionRepositoryProvider).upsert(inspection, projectId);
  }

  return true;
}
