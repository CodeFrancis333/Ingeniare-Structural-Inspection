import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../presentation/selection_provider.dart';
import '../../../core/providers.dart';
import '../domain/commands.dart';
import 'history_provider.dart';
import 'snap_provider.dart';

class PropertiesPanel extends ConsumerStatefulWidget {
  final String projectId;

  const PropertiesPanel({super.key, required this.projectId});

  @override
  ConsumerState<PropertiesPanel> createState() => _PropertiesPanelState();
}

class _PropertiesPanelState extends ConsumerState<PropertiesPanel> {
  final _tagController = TextEditingController();
  final _remarksController = TextEditingController();
  final _sectionController = TextEditingController();
  final _materialController = TextEditingController();

  @override
  void dispose() {
    _tagController.dispose();
    _remarksController.dispose();
    _sectionController.dispose();
    _materialController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(selectionProvider);
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final snapEnabled = ref.watch(snapEnabledProvider);

    if (activeLevelId == null) {
      return const ListTile(
        title: Text('Properties'),
        subtitle: Text('Select an active level'),
      );
    }

    final nodesAsync = ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final elementsAsync = ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: activeLevelId)));

    return nodesAsync.when(
      data: (nodes) {
        return elementsAsync.when(
          data: (elements) {
            if (selection.nodeId != null) {
              final node = nodes.firstWhere(
                (n) => n.id == selection.nodeId,
                orElse: () => const Node(id: '', levelId: '', x: 0, y: 0),
              );
              if (node.id.isEmpty) {
                return const ListTile(title: Text('Properties'), subtitle: Text('Node not found'));
              }
              return Column(
                children: [
                  ListTile(
                    title: const Text('Node'),
                    subtitle: Text('X: ${node.x.toStringAsFixed(2)}, Y: ${node.y.toStringAsFixed(2)}'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete node?'),
                          content: const Text('Connected beams will also be removed.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (confirmed != true) return;

                      // delete beams connected to this node (web/in-memory)
                      for (final element in elements) {
                        if (element.startNodeId == node.id || element.endNodeId == node.id) {
                          await ref.read(elementRepositoryProvider).delete(element.id, widget.projectId);
                        }
                      }
                      await ref.read(nodeRepositoryProvider).delete(node.id, widget.projectId);
                      ref.read(selectionProvider.notifier).clear();
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete Node'),
                  ),
                ],
              );
            }

            if (selection.elementId != null) {
              final element = elements.firstWhere(
                (e) => e.id == selection.elementId,
                orElse: () => const model.Element(
                  id: '',
                  levelId: '',
                  type: model.ElementType.beam,
                  startNodeId: '',
                  endNodeId: '',
                  tag: null,
                  remarks: null,
                  section: null,
                  material: null,
                ),
              );
              if (element.id.isEmpty) {
                return const ListTile(title: Text('Properties'), subtitle: Text('Element not found'));
              }

              _tagController.text = element.tag ?? '';
              _remarksController.text = element.remarks ?? '';
              _sectionController.text = element.section ?? '';
              _materialController.text = element.material ?? '';

              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Beam', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Start: ${element.startNodeId}'),
                    Text('End: ${element.endNodeId}'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tagController,
                      decoration: const InputDecoration(labelText: 'Tag'),
                    ),
                    TextField(
                      controller: _sectionController,
                      decoration: const InputDecoration(labelText: 'Section'),
                    ),
                    TextField(
                      controller: _materialController,
                      decoration: const InputDecoration(labelText: 'Material'),
                    ),
                    TextField(
                      controller: _remarksController,
                      decoration: const InputDecoration(labelText: 'Remarks'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        final updated = element.copyWith(
                          tag: _tagController.text.trim().isEmpty ? null : _tagController.text.trim(),
                          remarks: _remarksController.text.trim().isEmpty ? null : _remarksController.text.trim(),
                          section: _sectionController.text.trim().isEmpty ? null : _sectionController.text.trim(),
                          material: _materialController.text.trim().isEmpty ? null : _materialController.text.trim(),
                        );
                        await ref.read(elementRepositoryProvider).update(updated, widget.projectId);
                      },
                      child: const Text('Save Properties'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await ref.read(historyProvider).execute(
                              DeleteBeamCommand(
                                ref.read(elementRepositoryProvider),
                                widget.projectId,
                                element,
                              ),
                            );
                        ref.read(selectionProvider.notifier).clear();
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete Beam'),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                ListTile(
                  title: const Text('Properties'),
                  subtitle: const Text('Select a node or beam'),
                  trailing: Switch(
                    value: snapEnabled,
                    onChanged: (value) => ref.read(snapEnabledProvider.notifier).state = value,
                  ),
                ),
                const ListTile(
                  title: Text('Snap to Grid'),
                  subtitle: Text('Toggle snapping while placing or moving nodes'),
                ),
              ],
            );
          },
          loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading...')),
          error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
        );
      },
      loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading...')),
      error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
    );
  }
}
