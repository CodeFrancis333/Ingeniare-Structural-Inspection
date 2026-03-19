import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../elements/domain/element.dart' as model;
import '../elements/presentation/elements_provider.dart';
import '../grids/domain/grid_line.dart';
import '../inspections/domain/inspection.dart';
import '../inspections/presentation/inspections_provider.dart';
import '../levels/presentation/levels_provider.dart';
import '../materials/presentation/materials_provider.dart';
import '../nodes/domain/node.dart';
import '../nodes/presentation/nodes_provider.dart';
import '../sections/presentation/sections_provider.dart';
import 'smod_exporter.dart';

class ExportButton extends ConsumerWidget {
  final String projectId;

  const ExportButton({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Export .smod',
      icon: const Icon(Icons.download),
      onPressed: () async {
        final project = await ref.read(projectRepositoryProvider).getById(projectId);
        if (project == null) return;

        final levels = await ref.read(levelsProvider(projectId).future);
        final grids = await ref.read(gridRepositoryProvider).watchGridLines(projectId, null).first;
        final materials = await ref.read(materialsProvider(projectId).future);
        final sections = await ref.read(sectionsProvider(projectId).future);

        final allNodes = <Node>[];
        final allElements = <model.Element>[];
        final allInspections = <Inspection>[];

        for (final level in levels) {
          final nodes = await ref.read(nodesProvider(NodeQuery(projectId: projectId, levelId: level.id)).future);
          final elements =
              await ref.read(elementsProvider(ElementQuery(projectId: projectId, levelId: level.id)).future);
          allNodes.addAll(nodes);
          allElements.addAll(elements);
        }

        for (final element in allElements) {
          final inspections = await ref
              .read(inspectionsProvider(InspectionQuery(projectId: projectId, elementId: element.id)).future);
          allInspections.addAll(inspections);
        }

        final exportedPath = await exportSmod(
          project: project,
          levels: levels,
          grids: _dedupeGrids(grids),
          materials: materials,
          sections: sections,
          nodes: allNodes,
          elements: allElements,
          inspections: allInspections,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(exportedPath == null ? 'Export cancelled' : 'Export complete')),
          );
        }
      },
    );
  }
}

List<GridLine> _dedupeGrids(List<GridLine> lines) {
  final seen = <String>{};
  final result = <GridLine>[];
  for (final line in lines) {
    if (seen.add(line.id)) {
      result.add(line);
    }
  }
  return result;
}
