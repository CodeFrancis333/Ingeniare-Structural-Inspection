import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../elements/domain/element.dart';
import '../grids/domain/grid_line.dart';
import '../inspections/domain/inspection.dart';
import '../levels/domain/level.dart';
import '../materials/domain/material.dart';
import '../nodes/domain/node.dart';
import '../projects/domain/project.dart';
import '../sections/domain/section.dart';

Future<String?> exportSmod({
  required Project project,
  required List<Level> levels,
  required List<GridLine> grids,
  required List<Material> materials,
  required List<Section> sections,
  required List<Node> nodes,
  required List<Element> elements,
  required List<Inspection> inspections,
}) async {
  final manifest = {
    'format': 'SMOD',
    'format_version': '1.0.0',
    'app_version': '0.1.0',
    'project_name': project.name,
    'created_at': project.createdAt.toIso8601String(),
    'updated_at': project.updatedAt.toIso8601String(),
    'units': project.units,
  };

  final projectJson = jsonEncode(project.toJson());
  final levelsJson = jsonEncode(levels.map((l) => l.toJson()).toList());
  final gridsJson = jsonEncode(grids.map((g) => g.toJson()).toList());
  final materialsJson = jsonEncode(materials.map((m) => m.toJson()).toList());
  final sectionsJson = jsonEncode(sections.map((s) => s.toJson()).toList());
  final nodesJson = jsonEncode(nodes.map((n) => n.toJson()).toList());
  final elementsJson = jsonEncode(elements.map((e) => e.toJson()).toList());
  final inspectionsJson = jsonEncode(inspections.map((i) => i.toJson()).toList());

  final archive = Archive()
    ..addFile(ArchiveFile('manifest.json', 0, utf8.encode(jsonEncode(manifest))))
    ..addFile(ArchiveFile('project.json', 0, utf8.encode(projectJson)))
    ..addFile(ArchiveFile('levels.json', 0, utf8.encode(levelsJson)))
    ..addFile(ArchiveFile('grids.json', 0, utf8.encode(gridsJson)))
    ..addFile(ArchiveFile('materials.json', 0, utf8.encode(materialsJson)))
    ..addFile(ArchiveFile('sections.json', 0, utf8.encode(sectionsJson)))
    ..addFile(ArchiveFile('nodes.json', 0, utf8.encode(nodesJson)))
    ..addFile(ArchiveFile('elements.json', 0, utf8.encode(elementsJson)))
    ..addFile(ArchiveFile('inspections.json', 0, utf8.encode(inspectionsJson)));

  final bytes = ZipEncoder().encode(archive);
  if (bytes == null) return null;

  final dir = await getTemporaryDirectory();
  final tempFile = File('${dir.path}/${project.name}.smod');
  await tempFile.writeAsBytes(bytes, flush: true);

  final result = await FilePicker.platform.saveFile(
    dialogTitle: 'Save SMOD file',
    fileName: '${project.name}.smod',
  );

  if (result == null) return null;

  await tempFile.copy(result);
  return result;
}
