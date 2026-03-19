import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../grids/presentation/grids_panel.dart';
import '../../levels/presentation/levels_panel.dart';
import '../../materials/presentation/materials_panel.dart';
import '../../sections/presentation/sections_panel.dart';
import '../domain/tool_mode.dart';
import '../domain/view_mode.dart';
import 'canvas_3d_preview.dart';
import 'canvas_viewport.dart';
import 'history_provider.dart';
import 'properties_panel.dart';
import 'snap_provider.dart';
import 'tool_mode_provider.dart';
import 'view_mode_provider.dart';
import '../../inspections/presentation/inspection_panel.dart';
import '../../files/export_button.dart';
import '../../files/import_button.dart';

class ModellingWorkspaceScreen extends ConsumerWidget {
  final String projectId;

  const ModellingWorkspaceScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolMode = ref.watch(toolModeProvider);
    final viewMode = ref.watch(viewModeProvider);
    final history = ref.watch(historyProvider);
    final snapEnabled = ref.watch(snapEnabledProvider);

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

          final leftPanel = ListView(
            children: [
              const ListTile(
                title: Text('Project Tree'),
                subtitle: Text('Project structure here'),
              ),
              LevelsPanel(projectId: projectId),
              GridsPanel(projectId: projectId),
              MaterialsPanel(projectId: projectId),
              SectionsPanel(projectId: projectId),
            ],
          );

          final rightPanel = ListView(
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
          );

          final canvas = Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: viewMode == ViewMode.plan2d
                ? CanvasViewport(projectId: projectId)
                : Canvas3DPreview(projectId: projectId),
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
              SizedBox(width: 280, child: leftPanel),
              const VerticalDivider(width: 1),
              Expanded(child: canvas),
              const VerticalDivider(width: 1),
              SizedBox(width: 320, child: rightPanel),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomAppBar(
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ToolButton(mode: ToolMode.select, icon: Icons.mouse, label: 'Select'),
              _ToolButton(mode: ToolMode.grid, icon: Icons.grid_on, label: 'Grid'),
              _ToolButton(mode: ToolMode.node, icon: Icons.circle, label: 'Node'),
              _ToolButton(mode: ToolMode.beam, icon: Icons.timeline, label: 'Beam'),
              _ToolButton(mode: ToolMode.column, icon: Icons.view_column, label: 'Column'),
              _ToolButton(mode: ToolMode.wall, icon: Icons.crop_square, label: 'Wall'),
              _ToolButton(mode: ToolMode.slab, icon: Icons.layers, label: 'Slab'),
              _ToolButton(mode: ToolMode.footing, icon: Icons.square_foot, label: 'Footing'),
              _ToolButton(mode: ToolMode.brace, icon: Icons.change_history, label: 'Brace'),
              _ToolButton(mode: ToolMode.note, icon: Icons.note_add, label: 'Note'),
              _ToolButton(mode: ToolMode.measure, icon: Icons.straighten, label: 'Measure'),
            ],
          ),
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).colorScheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: selected ? Theme.of(context).colorScheme.onPrimaryContainer : null),
        ),
      ),
    );
  }
}
