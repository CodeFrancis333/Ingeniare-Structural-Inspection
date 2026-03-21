import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/undo/undo_command.dart';
import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../files/export_button.dart';
import '../../files/import_button.dart';
import '../../grids/presentation/grids_provider.dart';
import '../../grids/presentation/grids_panel.dart';
import '../../grids/domain/grid_line.dart';
import '../../inspections/presentation/inspection_panel.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../levels/domain/level.dart';
import '../../levels/presentation/levels_provider.dart';
import '../../levels/presentation/levels_panel.dart';
import '../../materials/domain/material.dart' as mat;
import '../../materials/presentation/materials_panel.dart';
import '../../materials/presentation/materials_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../sections/domain/section.dart';
import '../../sections/presentation/sections_provider.dart';
import '../../sections/presentation/sections_panel.dart';
import '../domain/commands.dart';
import '../domain/topology_actions.dart';
import '../domain/tool_mode.dart';
import '../domain/view_mode.dart';
import 'canvas_3d_preview.dart';
import 'canvas_viewport.dart';
import 'history_provider.dart';
import 'member_geometry_provider.dart';
import 'properties_panel.dart';
import 'draw_member_draft_provider.dart';
import 'selection_provider.dart';
import 'snap_provider.dart';
import 'tool_mode_provider.dart';
import 'view_mode_provider.dart';

class ModellingWorkspaceScreen extends ConsumerWidget {
  final String projectId;

  const ModellingWorkspaceScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolMode = ref.watch(toolModeProvider);
    final viewMode = ref.watch(viewModeProvider);
    final history = ref.watch(historyProvider);
    final snapEnabled = ref.watch(snapEnabledProvider);
    final showMemberGeometry = ref.watch(showMemberGeometryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelling Workspace'),
        actions: [
          IconButton(
            onPressed: history.canUndo ? () => history.undo() : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            onPressed: history.canRedo ? () => history.redo() : null,
            icon: const Icon(Icons.redo),
          ),
          ImportButton(projectId: projectId),
          ExportButton(projectId: projectId),
          IconButton(
            tooltip: snapEnabled ? 'Snap: On' : 'Snap: Off',
            icon: Icon(snapEnabled ? Icons.grid_on : Icons.grid_off),
            onPressed: () => ref.read(snapEnabledProvider.notifier).state = !snapEnabled,
          ),
          const SizedBox(width: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: false, label: Text('Lines'), icon: Icon(Icons.timeline)),
              ButtonSegment<bool>(value: true, label: Text('Geometry'), icon: Icon(Icons.view_in_ar)),
            ],
            selected: {showMemberGeometry},
            onSelectionChanged: (value) {
              ref.read(showMemberGeometryProvider.notifier).state = value.first;
            },
          ),
          const SizedBox(width: 8),
          SegmentedButton<ViewMode>(
            segments: const [
              ButtonSegment(value: ViewMode.plan2d, label: Text('2D Plan')),
              ButtonSegment(value: ViewMode.view3d, label: Text('3D View')),
            ],
            selected: {viewMode},
            onSelectionChanged: (value) {
              ref.read(viewModeProvider.notifier).state = value.first;
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 900;
          final surface = Theme.of(context).colorScheme.surface;

          final leftPanel = _PanelShell(
            title: 'Project',
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const ListTile(
                  title: Text('Project Tree'),
                  subtitle: Text('Levels, grids, libraries, and workspace references'),
                ),
                LevelsPanel(projectId: projectId),
                GridsPanel(projectId: projectId),
                MaterialsPanel(projectId: projectId),
                SectionsPanel(projectId: projectId),
              ],
            ),
          );

          final rightPanel = _PanelShell(
            title: 'Details',
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                PropertiesPanel(projectId: projectId),
                const Divider(height: 1),
                InspectionPanel(projectId: projectId),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Active tool'),
                  subtitle: Text(toolMode.name),
                ),
              ],
            ),
          );

          final canvas = Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFD9E1DE)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: viewMode == ViewMode.plan2d
                        ? CanvasViewport(projectId: projectId)
                        : Canvas3DPreview(projectId: projectId),
                  ),
                ),
                const Positioned(
                  top: 16,
                  left: 16,
                  child: _CanvasBadge(),
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: _SelectionActionBar(projectId: projectId),
                ),
                if (toolMode == ToolMode.beam)
                  Positioned(
                    left: 16,
                    bottom: 16,
                    child: _DrawMemberBar(projectId: projectId),
                  ),
              ],
            ),
          );

          if (isCompact) {
            return Column(
              children: [
                Expanded(child: canvas),
                SizedBox(
                  height: 280,
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const Divider(height: 1),
                        const TabBar(
                          tabs: [
                            Tab(text: 'Project'),
                            Tab(text: 'Details'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              leftPanel,
                              rightPanel,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              SizedBox(width: 300, child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 0, 12), child: leftPanel)),
              Expanded(child: canvas),
              SizedBox(width: 340, child: Padding(padding: const EdgeInsets.fromLTRB(0, 12, 12, 12), child: rightPanel)),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomAppBar(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: const [
              _ToolButton(mode: ToolMode.select, icon: Icons.mouse, label: 'Select'),
              _ToolButton(mode: ToolMode.grid, icon: Icons.grid_on, label: 'Grid'),
              _ToolButton(mode: ToolMode.node, icon: Icons.circle, label: 'Node'),
              _ToolButton(mode: ToolMode.beam, icon: Icons.timeline, label: 'Draw Member'),
              _ToolButton(mode: ToolMode.column, icon: Icons.view_column, label: 'Column'),
              _ToolButton(mode: ToolMode.slab, icon: Icons.layers, label: 'Slab'),
              _ToolButton(mode: ToolMode.footing, icon: Icons.square_foot, label: 'Footing'),
              _ToolButton(mode: ToolMode.note, icon: Icons.note_add, label: 'Note'),
              _ToolButton(mode: ToolMode.measure, icon: Icons.straighten, label: 'Measure'),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionActionBar extends ConsumerWidget {
  const _SelectionActionBar({required this.projectId});

  final String projectId;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _hasCoincidentNode(
    List<Node> nodes,
    Node candidate, {
    Set<String> ignoredNodeIds = const <String>{},
  }) {
    for (final node in nodes) {
      if (ignoredNodeIds.contains(node.id)) continue;
      if ((node.x - candidate.x).abs() <= 0.001 && (node.y - candidate.y).abs() <= 0.001) {
        return true;
      }
    }
    return false;
  }

  bool _hasDuplicateMember(
    List<model.Element> elements,
    model.ElementType type,
    String startNodeId,
    String endNodeId,
  ) {
    return elements.any(
      (element) =>
          element.type == type &&
          ((element.startNodeId == startNodeId && element.endNodeId == endNodeId) ||
              (element.startNodeId == endNodeId && element.endNodeId == startNodeId)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(selectionProvider);
    final toolMode = ref.watch(toolModeProvider);
    final additiveSelection = ref.watch(additiveSelectionProvider);
    if (selection.isEmpty && toolMode != ToolMode.select) {
      return const SizedBox.shrink();
    }

    final levelId = ref.watch(activeLevelIdProvider(projectId));
    if (levelId == null && !selection.isEmpty) {
      return const SizedBox.shrink();
    }

    final nodes = levelId == null
        ? const <Node>[]
        : (ref.watch(nodesProvider(NodeQuery(projectId: projectId, levelId: levelId))).asData?.value ?? const <Node>[]);
    final elements = levelId == null
        ? const <model.Element>[]
        : (ref.watch(elementsProvider(ElementQuery(projectId: projectId, levelId: levelId))).asData?.value ??
            const <model.Element>[]);
    final levels = ref.watch(levelsProvider(projectId)).asData?.value ?? const <Level>[];
    final gridLines = ref.watch(gridLinesProvider(projectId)).asData?.value ?? const <GridLine>[];
    final activeLevel = levelId == null ? null : levels.where((level) => level.id == levelId).firstOrNull;
    final selectedNodeCount = selection.nodeIds.length;
    final selectedElementCount = selection.elementIds.length;
    final canEditNodes = selectedNodeCount > 0 && selectedElementCount == 0;
    final canEditElementProperties = selectedElementCount > 0;
    final canDuplicateElements = selectedNodeCount == 0 && selectedElementCount > 0;
    final canTranslateElements = selectedNodeCount == 0 && selectedElementCount > 0;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(235),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFD9E1DE)),
            boxShadow: const [
              BoxShadow(
                blurRadius: 20,
                offset: Offset(0, 10),
                color: Color(0x19000000),
              ),
            ],
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (toolMode == ToolMode.select)
                _ActionChipButton(
                  icon: additiveSelection ? Icons.touch_app : Icons.pan_tool_outlined,
                  label: additiveSelection ? 'Tap+ On' : 'Tap+ Off',
                  enabled: true,
                  onPressed: () =>
                      ref.read(additiveSelectionProvider.notifier).state = !additiveSelection,
                ),
              _SelectionCountChip(
                label: selection.isEmpty
                    ? 'Selection ready'
                    : _selectionSummary(selectedNodeCount, selectedElementCount),
              ),
              if (!selection.isEmpty) ...[
              _ActionChipButton(
                icon: Icons.tune,
                label: 'Properties',
                enabled: canEditElementProperties,
                onPressed: canEditElementProperties
                    ? () => _showPropertiesSheet(context, projectId)
                    : null,
              ),
              _ActionChipButton(
                icon: Icons.copy_all,
                label: 'Duplicate',
                enabled: canEditNodes || canDuplicateElements,
                onPressed: canEditNodes || canDuplicateElements
                    ? () => _duplicateSelection(context, ref, projectId, levelId!, activeLevel, gridLines, nodes, elements, selection)
                    : null,
              ),
              _ActionChipButton(
                icon: Icons.open_with,
                label: 'Translate',
                enabled: canEditNodes || canTranslateElements,
                onPressed: canEditNodes || canTranslateElements
                    ? () => _translateSelection(context, ref, projectId, activeLevel, gridLines, nodes, elements, selection)
                    : null,
              ),
              _ActionChipButton(
                icon: Icons.delete_outline,
                label: 'Delete',
                enabled: true,
                onPressed: () => _deleteSelection(context, ref, projectId, nodes, elements, selection),
              ),
              _ActionChipButton(
                icon: Icons.clear,
                label: 'Clear',
                enabled: true,
                onPressed: () => ref.read(selectionProvider.notifier).clear(),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _selectionSummary(int nodeCount, int elementCount) {
    final parts = <String>[];
    if (nodeCount > 0) {
      parts.add('$nodeCount node${nodeCount == 1 ? '' : 's'}');
    }
    if (elementCount > 0) {
      parts.add('$elementCount member${elementCount == 1 ? '' : 's'}');
    }
    return '${parts.join(', ')} selected';
  }

  Future<void> _showPropertiesSheet(BuildContext context, String projectId) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) {
        return FractionallySizedBox(
          heightFactor: 0.82,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    Text('Selection Properties', style: Theme.of(context).textTheme.titleLarge),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    PropertiesPanel(projectId: projectId),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _duplicateNodes(
    BuildContext context,
    WidgetRef ref,
    String projectId,
    String levelId,
    Level? activeLevel,
    List<GridLine> gridLines,
    List<Node> nodes,
    SelectionState selection,
  ) async {
    final offset = await _showOffsetDialog(context, title: 'Duplicate Nodes', confirmLabel: 'Duplicate');
    if (offset == null) return;
    if (!context.mounted) return;
    if (offset == Offset.zero) {
      _showMessage(context, 'Enter a non-zero offset to duplicate nodes.');
      return;
    }

    final selectedNodes = nodes.where((node) => selection.nodeIds.contains(node.id)).toList();
    if (selectedNodes.isEmpty) {
      _showMessage(context, 'Select at least one node to duplicate.');
      return;
    }

    final commands = <UndoCommand>[];
    final duplicatedNodes = <Node>[];
    final newNodeIds = <String>{};
    for (final node in selectedNodes) {
      final duplicate = Node(
        id: DateTime.now().microsecondsSinceEpoch.toString() + newNodeIds.length.toString(),
        levelId: levelId,
        x: node.x + offset.dx,
        y: node.y + offset.dy,
      );
      if (_hasCoincidentNode(nodes, duplicate) || _hasCoincidentNode(duplicatedNodes, duplicate)) {
        _showMessage(context, 'Duplicate nodes cannot land on an existing node.');
        return;
      }
      duplicatedNodes.add(duplicate);
      commands.add(
        DuplicateNodeCommand(
          ref.read(nodeRepositoryProvider),
          projectId,
          duplicate,
        ),
      );
      newNodeIds.add(duplicate.id);
    }
    commands.addAll(
      buildAutoGridCommandsForNodes(
        nodes: duplicatedNodes,
        level: activeLevel,
        existingLines: gridLines,
        gridRepo: ref.read(gridRepositoryProvider),
        projectId: projectId,
      ),
    );

    if (commands.isEmpty) return;
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).replace(nodeIds: newNodeIds);
  }

  Future<void> _duplicateSelection(
    BuildContext context,
    WidgetRef ref,
    String projectId,
    String levelId,
    Level? activeLevel,
    List<GridLine> gridLines,
    List<Node> nodes,
    List<model.Element> elements,
    SelectionState selection,
  ) async {
    if (selection.nodeIds.isNotEmpty && selection.elementIds.isEmpty) {
      await _duplicateNodes(context, ref, projectId, levelId, activeLevel, gridLines, nodes, selection);
      return;
    }

    if (selection.elementIds.isEmpty) {
      _showMessage(context, 'Select members to duplicate.');
      return;
    }

    final offset = await _showOffsetDialog(context, title: 'Duplicate Members', confirmLabel: 'Duplicate');
    if (offset == null) return;
    if (!context.mounted) return;
    if (offset == Offset.zero) {
      _showMessage(context, 'Enter a non-zero offset to duplicate members.');
      return;
    }

    final selectedElements = elements.where((element) => selection.elementIds.contains(element.id)).toList();
    if (selectedElements.isEmpty) {
      _showMessage(context, 'Selected members could not be resolved.');
      return;
    }

    final nodeIds = <String>{
      for (final element in selectedElements) element.startNodeId,
      for (final element in selectedElements) element.endNodeId,
    };
    final sourceNodes = nodes.where((node) => nodeIds.contains(node.id)).toList();
    if (sourceNodes.length != nodeIds.length) {
      _showMessage(context, 'Some member nodes are missing. Reopen the level and try again.');
      return;
    }

    final nodeRepo = ref.read(nodeRepositoryProvider);
    final elementRepo = ref.read(elementRepositoryProvider);
    final commands = <UndoCommand>[];
    final duplicatedNodes = <Node>[];
    final nodeIdMap = <String, String>{};
    final newElementIds = <String>{};

    for (var index = 0; index < sourceNodes.length; index++) {
      final node = sourceNodes[index];
      final newId = '${DateTime.now().microsecondsSinceEpoch}$index';
      final duplicate = Node(
        id: newId,
        levelId: levelId,
        x: node.x + offset.dx,
        y: node.y + offset.dy,
      );
      if (_hasCoincidentNode(nodes, duplicate) || _hasCoincidentNode(duplicatedNodes, duplicate)) {
        _showMessage(context, 'Duplicated members would create overlapping nodes.');
        return;
      }
      nodeIdMap[node.id] = newId;
      duplicatedNodes.add(duplicate);
      commands.add(
        DuplicateNodeCommand(
          nodeRepo,
          projectId,
          duplicate,
        ),
      );
    }

    final seed = DateTime.now().microsecondsSinceEpoch;
    for (var index = 0; index < selectedElements.length; index++) {
      final element = selectedElements[index];
      final duplicated = model.Element(
        id: '${seed}e$index',
        levelId: element.levelId,
        type: element.type,
        startNodeId: nodeIdMap[element.startNodeId] ?? element.startNodeId,
        endNodeId: nodeIdMap[element.endNodeId] ?? element.endNodeId,
        tag: element.tag,
        remarks: element.remarks,
        section: element.section,
        material: element.material,
        width: element.width,
        height: element.height,
        thickness: element.thickness,
        betaAngle: element.betaAngle,
      );
      if (_hasDuplicateMember(
        elements,
        duplicated.type,
        duplicated.startNodeId,
        duplicated.endNodeId,
      )) {
        _showMessage(context, 'Duplicated members would overlap existing members.');
        return;
      }
      commands.add(AddElementCommand(elementRepo, projectId, duplicated));
      newElementIds.add(duplicated.id);
    }

    commands.addAll(
      buildAutoGridCommandsForNodes(
        nodes: duplicatedNodes,
        level: activeLevel,
        existingLines: gridLines,
        gridRepo: ref.read(gridRepositoryProvider),
        projectId: projectId,
      ),
    );

    if (commands.isEmpty) return;
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).replace(elementIds: newElementIds);
  }

  Future<void> _translateNodes(
    BuildContext context,
    WidgetRef ref,
    String projectId,
    Level? activeLevel,
    List<GridLine> gridLines,
    List<Node> nodes,
    List<model.Element> elements,
    SelectionState selection,
  ) async {
    final offset = await _showOffsetDialog(context, title: 'Translate Nodes', confirmLabel: 'Move');
    if (offset == null) return;
    if (!context.mounted) return;
    if (offset == Offset.zero) {
      _showMessage(context, 'Enter a non-zero offset to translate nodes.');
      return;
    }

    final selectedNodes = nodes.where((node) => selection.nodeIds.contains(node.id)).toList();
    if (selectedNodes.isEmpty) {
      _showMessage(context, 'Select at least one node to translate.');
      return;
    }

    final movedNodes = selectedNodes
        .map(
          (node) => Node(
            id: node.id,
            levelId: node.levelId,
            x: node.x + offset.dx,
            y: node.y + offset.dy,
          ),
        )
        .toList();

    for (final moved in movedNodes) {
      if (_hasCoincidentNode(nodes, moved, ignoredNodeIds: selection.nodeIds) ||
          _hasCoincidentNode(movedNodes, moved, ignoredNodeIds: {moved.id})) {
        _showMessage(context, 'Translated nodes cannot collide with another node.');
        return;
      }
    }

    final commands = selectedNodes
        .map(
          (node) {
            final target = movedNodes.firstWhere((moved) => moved.id == node.id);
            return MoveNodeCommand(
              ref.read(nodeRepositoryProvider),
              projectId,
              node,
              target,
            );
          },
        )
        .cast<UndoCommand>()
        .toList();
    commands.addAll(
      buildSplitCommandsForMovedNodes(
        movedNodes: movedNodes,
        elements: elements,
        nodes: nodes,
        elementRepo: ref.read(elementRepositoryProvider),
        projectId: projectId,
      ),
    );
    commands.addAll(
      buildAutoGridCommandsForNodes(
        nodes: movedNodes,
        level: activeLevel,
        existingLines: gridLines,
        gridRepo: ref.read(gridRepositoryProvider),
        projectId: projectId,
      ),
    );

    if (commands.isEmpty) return;
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    if (!context.mounted) return;
  }

  Future<void> _translateSelection(
    BuildContext context,
    WidgetRef ref,
    String projectId,
    Level? activeLevel,
    List<GridLine> gridLines,
    List<Node> nodes,
    List<model.Element> elements,
    SelectionState selection,
  ) async {
    if (selection.nodeIds.isNotEmpty && selection.elementIds.isEmpty) {
      await _translateNodes(context, ref, projectId, activeLevel, gridLines, nodes, elements, selection);
      return;
    }

    if (selection.elementIds.isEmpty) {
      _showMessage(context, 'Select members to translate.');
      return;
    }

    final offset = await _showOffsetDialog(context, title: 'Translate Members', confirmLabel: 'Move');
    if (offset == null) return;
    if (!context.mounted) return;
    if (offset == Offset.zero) {
      _showMessage(context, 'Enter a non-zero offset to translate members.');
      return;
    }

    final selectedElements = elements.where((element) => selection.elementIds.contains(element.id)).toList();
    if (selectedElements.isEmpty) {
      _showMessage(context, 'Selected members could not be resolved.');
      return;
    }
    final nodeIds = <String>{
      for (final element in selectedElements) element.startNodeId,
      for (final element in selectedElements) element.endNodeId,
    };
    final selectedNodes = nodes.where((node) => nodeIds.contains(node.id)).toList();
    if (selectedNodes.length != nodeIds.length) {
      _showMessage(context, 'Some member nodes are missing. Reopen the level and try again.');
      return;
    }

    final movedNodes = selectedNodes
        .map(
          (node) => Node(
            id: node.id,
            levelId: node.levelId,
            x: node.x + offset.dx,
            y: node.y + offset.dy,
          ),
        )
        .toList();

    for (final moved in movedNodes) {
      if (_hasCoincidentNode(nodes, moved, ignoredNodeIds: nodeIds) ||
          _hasCoincidentNode(movedNodes, moved, ignoredNodeIds: {moved.id})) {
        _showMessage(context, 'Translated members cannot collapse onto another node.');
        return;
      }
    }

    final commands = selectedNodes
        .map(
          (node) {
            final target = movedNodes.firstWhere((moved) => moved.id == node.id);
            return MoveNodeCommand(
              ref.read(nodeRepositoryProvider),
              projectId,
              node,
              target,
            );
          },
        )
        .cast<UndoCommand>()
        .toList();
    commands.addAll(
      buildSplitCommandsForMovedNodes(
        movedNodes: movedNodes,
        elements: elements,
        nodes: nodes,
        elementRepo: ref.read(elementRepositoryProvider),
        projectId: projectId,
      ),
    );
    commands.addAll(
      buildAutoGridCommandsForNodes(
        nodes: movedNodes,
        level: activeLevel,
        existingLines: gridLines,
        gridRepo: ref.read(gridRepositoryProvider),
        projectId: projectId,
      ),
    );

    if (commands.isEmpty) return;
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    if (!context.mounted) return;
  }

  Future<void> _deleteSelection(
    BuildContext context,
    WidgetRef ref,
    String projectId,
    List<Node> nodes,
    List<model.Element> elements,
    SelectionState selection,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Selection'),
          content: Text(
            'Delete ${_selectionSummary(selection.nodeIds.length, selection.elementIds.length)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    final elementRepo = ref.read(elementRepositoryProvider);
    final selectedNodes = nodes.where((node) => selection.nodeIds.contains(node.id)).toList();
    final explicitElements = elements.where((element) => selection.elementIds.contains(element.id)).toList();
    final nodeDeleteCommands = buildDeleteNodeCommands(
      nodesToDelete: selectedNodes,
      elements: elements,
      nodeRepo: ref.read(nodeRepositoryProvider),
      elementRepo: elementRepo,
      projectId: projectId,
      nodes: nodes,
    );

    final nodeDeletedElementIds = <String>{};
    for (final node in selectedNodes) {
      for (final element in elements) {
        if (element.startNodeId == node.id || element.endNodeId == node.id) {
          nodeDeletedElementIds.add(element.id);
        }
      }
    }

    final commands = <UndoCommand>[
      for (final element in explicitElements)
        if (!nodeDeletedElementIds.contains(element.id))
        DeleteElementCommand(elementRepo, projectId, element),
      ...nodeDeleteCommands,
    ];

    if (commands.isEmpty) return;
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    ref.read(selectionProvider.notifier).clear();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selection deleted')),
      );
    }
  }
}

class _DrawMemberBar extends ConsumerStatefulWidget {
  const _DrawMemberBar({required this.projectId});

  final String projectId;

  @override
  ConsumerState<_DrawMemberBar> createState() => _DrawMemberBarState();
}

class _DrawMemberBarState extends ConsumerState<_DrawMemberBar> {
  late final TextEditingController _betaController;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _hasDuplicateMember(
    List<model.Element> elements,
    model.ElementType type,
    String startNodeId,
    String endNodeId,
  ) {
    return elements.any(
      (element) =>
          element.type == type &&
          ((element.startNodeId == startNodeId && element.endNodeId == endNodeId) ||
              (element.startNodeId == endNodeId && element.endNodeId == startNodeId)),
    );
  }

  @override
  void initState() {
    super.initState();
    _betaController = TextEditingController();
  }

  @override
  void dispose() {
    _betaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(drawMemberDraftProvider);
    final selection = ref.watch(selectionProvider);
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final sections = ref.watch(sectionsProvider(widget.projectId)).asData?.value ?? const <Section>[];
    final materials = ref.watch(materialsProvider(widget.projectId)).asData?.value ?? const <mat.Material>[];
    final elements = activeLevelId == null
        ? const <model.Element>[]
        : (ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: activeLevelId))).asData?.value ??
            const <model.Element>[]);
    final nodes = activeLevelId == null
        ? const <Node>[]
        : (ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: activeLevelId))).asData?.value ??
            const <Node>[]);

    if (_betaController.text != (draft.betaAngle?.toString() ?? '')) {
      _betaController.value = TextEditingValue(
        text: draft.betaAngle?.toString() ?? '',
        selection: TextSelection.collapsed(offset: (draft.betaAngle?.toString() ?? '').length),
      );
    }

    final category = switch (draft.memberType) {
      model.ElementType.wall => 'wall',
      model.ElementType.brace => 'brace',
      _ => 'beam',
    };
    final availableSections = sections.where((section) => section.category == category).toList(growable: false);
    final selectedSection = draft.sectionId == null
        ? null
        : availableSections.where((section) => section.id == draft.sectionId).firstOrNull;
    final selectedMaterial = selectedSection == null
        ? null
        : materials.where((material) => material.id == selectedSection.materialId).firstOrNull;
    final selectionNodePair = selection.nodeIds.length == 2 && selection.elementIds.isEmpty
        ? selection.nodeIds.toList(growable: false)
        : const <String>[];
    final startNodeId = draft.startNodeId ?? (selectionNodePair.isNotEmpty ? selectionNodePair.first : null);
    final endNodeId = draft.endNodeId ?? (selectionNodePair.length == 2 ? selectionNodePair.last : null);
    final canCreate = startNodeId != null && endNodeId != null && startNodeId != endNodeId && selectedSection != null;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(240),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD9E1DE)),
            boxShadow: const [
              BoxShadow(
                blurRadius: 20,
                offset: Offset(0, 10),
                color: Color(0x19000000),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Draw Member', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(width: 12),
                  Text(
                    endNodeId != null
                        ? 'Preview ready'
                        : startNodeId != null
                            ? 'Pick end node'
                            : 'Pick start node',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<model.ElementType>(
                      initialValue: draft.memberType,
                      decoration: const InputDecoration(labelText: 'Member Type'),
                      items: const [
                        DropdownMenuItem(value: model.ElementType.beam, child: Text('Beam')),
                        DropdownMenuItem(value: model.ElementType.wall, child: Text('Wall')),
                        DropdownMenuItem(value: model.ElementType.brace, child: Text('Brace')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        ref.read(drawMemberDraftProvider.notifier).setMemberType(value);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('draw-member-section-${draft.memberType.name}'),
                      initialValue: availableSections.any((section) => section.id == draft.sectionId) ? draft.sectionId : null,
                      decoration: const InputDecoration(labelText: 'Section'),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('Select section')),
                        for (final section in availableSections)
                          DropdownMenuItem<String?>(
                            value: section.id,
                            child: Text(section.name),
                          ),
                      ],
                      onChanged: (value) => ref.read(drawMemberDraftProvider.notifier).setSection(value),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _betaController,
                      decoration: const InputDecoration(labelText: 'Beta'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      onChanged: (value) =>
                          ref.read(drawMemberDraftProvider.notifier).setBetaAngle(double.tryParse(value.trim())),
                    ),
                  ),
                ],
              ),
              if (selectedSection != null) ...[
                const SizedBox(height: 10),
                Text(
                  selectedMaterial == null
                      ? selectedSection.name
                      : '${selectedSection.name} | ${selectedMaterial.name}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: selectionNodePair.length == 2
                        ? () => ref.read(drawMemberDraftProvider.notifier).setNodePair(
                              startNodeId: selectionNodePair.first,
                              endNodeId: selectionNodePair.last,
                            )
                        : null,
                    icon: const Icon(Icons.ads_click),
                    label: const Text('Use Selected Nodes'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => ref.read(drawMemberDraftProvider.notifier).clearNodes(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Clear Nodes'),
                  ),
                  FilledButton.icon(
                    onPressed: canCreate
                        ? () => _createMember(
                              context,
                              draft,
                              startNodeId: startNodeId,
                              endNodeId: endNodeId,
                              selectedSection: selectedSection,
                              materials: materials,
                              elements: elements,
                              nodes: nodes,
                            )
                        : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Create Member'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createMember(
    BuildContext context,
    DrawMemberDraft draft, {
    required String startNodeId,
    required String endNodeId,
    required Section selectedSection,
    required List<mat.Material> materials,
    required List<model.Element> elements,
    required List<Node> nodes,
  }) async {
    final startNode = nodes.where((node) => node.id == startNodeId).firstOrNull;
    final endNode = nodes.where((node) => node.id == endNodeId).firstOrNull;
    if (startNode == null || endNode == null) {
      _showMessage(context, 'Select two valid nodes before creating a member.');
      return;
    }
    if (startNode.id == endNode.id) {
      _showMessage(context, 'A member requires two different nodes.');
      return;
    }
    final expectedCategory = switch (draft.memberType) {
      model.ElementType.wall => 'wall',
      model.ElementType.brace => 'brace',
      _ => 'beam',
    };
    if (selectedSection.category != expectedCategory) {
      _showMessage(context, 'The selected section is not valid for this member type.');
      return;
    }
    final betaText = _betaController.text.trim();
    if (betaText.isNotEmpty && draft.betaAngle == null) {
      _showMessage(context, 'Enter a valid beta angle.');
      return;
    }
    if (_hasDuplicateMember(elements, draft.memberType, startNode.id, endNode.id)) {
      _showMessage(context, 'A member already exists between those nodes.');
      return;
    }
    if (draft.memberType == model.ElementType.wall && (selectedSection.width ?? selectedSection.depth) == null) {
      _showMessage(context, 'Wall sections require a thickness or depth.');
      return;
    }

    final material = materials.where((item) => item.id == selectedSection.materialId).firstOrNull;
    final type = draft.memberType;
    final tagPrefix = switch (type) {
      model.ElementType.wall => 'W',
      model.ElementType.brace => 'BR',
      _ => 'B',
    };
    final member = model.Element(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      levelId: startNode.levelId,
      type: type,
      startNodeId: startNode.id,
      endNodeId: endNode.id,
      tag: '$tagPrefix${elements.where((element) => element.type == type).length + 1}',
      remarks: null,
      section: selectedSection.id,
      material: material?.id,
      width: type == model.ElementType.wall ? null : selectedSection.width,
      height: selectedSection.depth,
      thickness: type == model.ElementType.wall ? (selectedSection.width ?? selectedSection.depth) : null,
      betaAngle: draft.betaAngle,
    );

    await ref.read(historyProvider).execute(
          AddElementCommand(ref.read(elementRepositoryProvider), widget.projectId, member),
        );
    if (!context.mounted) return;
    ref.read(drawMemberDraftProvider.notifier).clearNodes();
    ref.read(selectionProvider.notifier).replace(elementIds: {member.id});
    if (context.mounted) {
      _showMessage(context, '${member.type.name} created.');
    }
  }
}

class _SelectionCountChip extends StatelessWidget {
  const _SelectionCountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
      ),
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = enabled
        ? Theme.of(context).colorScheme.onSurface
        : Theme.of(context).colorScheme.onSurface.withAlpha(120);

    return InkWell(
      onTap: enabled ? onPressed : null,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFD9E1DE)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: foreground)),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends ConsumerWidget {
  final ToolMode mode;
  final IconData icon;
  final String label;

  const _ToolButton({
    required this.mode,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(toolModeProvider) == mode;

    return Tooltip(
      message: label,
      child: InkResponse(
        onTap: () => ref.read(toolModeProvider.notifier).state = mode,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).colorScheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? Colors.transparent : const Color(0xFFD9E1DE),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? Theme.of(context).colorScheme.onPrimaryContainer : null),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelShell extends StatelessWidget {
  const _PanelShell({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD9E1DE)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Row(
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _CanvasBadge extends StatelessWidget {
  const _CanvasBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(220),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFD9E1DE)),
      ),
      child: Text(
        'Field Modelling Canvas',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

Future<Offset?> _showOffsetDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
}) async {
  final dxController = TextEditingController(text: '0.0');
  final dyController = TextEditingController(text: '0.0');

  final result = await showDialog<Offset>(
    context: context,
    builder: (context) {
      String? errorText;
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: dxController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'dX'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dyController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'dY'),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      errorText!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final dx = double.tryParse(dxController.text.trim());
                  final dy = double.tryParse(dyController.text.trim());
                  if (dx == null || dy == null) {
                    setState(() => errorText = 'Enter valid numeric values for dX and dY.');
                    return;
                  }
                  if (dx == 0 && dy == 0) {
                    setState(() => errorText = 'Offset cannot be zero.');
                    return;
                  }
                  Navigator.of(context).pop(Offset(dx, dy));
                },
                child: Text(confirmLabel),
              ),
            ],
          );
        },
      );
    },
  );

  dxController.dispose();
  dyController.dispose();
  return result;
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
