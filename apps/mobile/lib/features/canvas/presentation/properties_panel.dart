import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../sections/presentation/sections_provider.dart';
import '../../materials/presentation/materials_provider.dart';
import '../domain/commands.dart';
import 'element_filter_provider.dart';
import 'history_provider.dart';
import 'selection_provider.dart';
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
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _thicknessController = TextEditingController();
  String? _selectedSectionId;
  String? _selectedMaterialId;
  String? _boundElementId;

  String _elementTitle(model.ElementType type) {
    switch (type) {
      case model.ElementType.beam:
        return 'Beam';
      case model.ElementType.column:
        return 'Column';
      case model.ElementType.wall:
        return 'Wall';
    }
  }

  String _elementCategory(model.ElementType type) {
    switch (type) {
      case model.ElementType.beam:
        return 'beam';
      case model.ElementType.column:
        return 'column';
      case model.ElementType.wall:
        return 'wall';
    }
  }

  double? _parseNullableNumber(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  void _clearBoundElement() {
    _boundElementId = null;
    _tagController.clear();
    _remarksController.clear();
    _widthController.clear();
    _heightController.clear();
    _thicknessController.clear();
    _selectedSectionId = null;
    _selectedMaterialId = null;
  }

  void _bindElement(model.Element element) {
    if (_boundElementId == element.id) return;
    _boundElementId = element.id;
    _tagController.text = element.tag ?? '';
    _remarksController.text = element.remarks ?? '';
    _widthController.text = element.width?.toStringAsFixed(2) ?? '';
    _heightController.text = element.height?.toStringAsFixed(2) ?? '';
    _thicknessController.text = element.thickness?.toStringAsFixed(2) ?? '';
    _selectedSectionId = element.section;
    _selectedMaterialId = element.material;
  }

  @override
  void dispose() {
    _tagController.dispose();
    _remarksController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _thicknessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(selectionProvider);
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final snapEnabled = ref.watch(snapEnabledProvider);

    if (activeLevelId == null) {
      _clearBoundElement();
      return const ListTile(
        title: Text('Properties'),
        subtitle: Text('Select an active level'),
      );
    }

    final nodesAsync = ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final elementsAsync = ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final sectionsAsync = ref.watch(sectionsProvider(widget.projectId));
    final materialsAsync = ref.watch(materialsProvider(widget.projectId));

    return nodesAsync.when(
      data: (nodes) {
        return elementsAsync.when(
          data: (elements) {
            if (selection.hasSingleNode) {
              _clearBoundElement();
              final node = nodes.firstWhere(
                (n) => n.id == selection.singleNodeId,
                orElse: () => const Node(id: '', levelId: '', x: 0, y: 0),
              );
              if (node.id.isEmpty) {
                return const ListTile(title: Text('Properties'), subtitle: Text('Node not found'));
              }

              final connectedElements = elements
                  .where((element) => element.startNodeId == node.id || element.endNodeId == node.id)
                  .toList(growable: false);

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
                          content: const Text('Connected elements will also be removed.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (confirmed != true) return;

                      await ref.read(historyProvider).execute(
                            DeleteNodeCommand(
                              ref.read(nodeRepositoryProvider),
                              ref.read(elementRepositoryProvider),
                              widget.projectId,
                              node,
                              connectedElements,
                            ),
                          );
                      ref.read(selectionProvider.notifier).clear();
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete Node'),
                  ),
                ],
              );
            }

            if (selection.hasSingleElement) {
              final element = elements.firstWhere(
                (e) => e.id == selection.singleElementId,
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
                  width: null,
                  height: null,
                  thickness: null,
                ),
              );
              if (element.id.isEmpty) {
                _clearBoundElement();
                return const ListTile(title: Text('Properties'), subtitle: Text('Element not found'));
              }

              _bindElement(element);

              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _elementTitle(element.type),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text('Start: ${element.startNodeId}'),
                    Text('End: ${element.endNodeId}'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tagController,
                      decoration: const InputDecoration(labelText: 'Tag'),
                    ),
                    sectionsAsync.when(
                      data: (sections) {
                        final allowed = sections.where((s) => s.category == _elementCategory(element.type)).toList();
                        if (_selectedSectionId != null && !allowed.any((s) => s.id == _selectedSectionId)) {
                          _selectedSectionId = null;
                        }
                        if (allowed.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'No sections available for ${_elementTitle(element.type).toLowerCase()}',
                              style: const TextStyle(color: Colors.black54),
                            ),
                          );
                        }
                        return DropdownButtonFormField<String?>(
                          key: ValueKey('section-${element.id}'),
                          initialValue: _selectedSectionId,
                          decoration: const InputDecoration(labelText: 'Section'),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('None')),
                            for (final s in allowed) DropdownMenuItem<String?>(value: s.id, child: Text(s.name)),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedSectionId = value);
                          },
                        );
                      },
                      loading: () => const Text('Loading sections...'),
                      error: (err, stack) => Text('Sections error: $err'),
                    ),
                    materialsAsync.when(
                      data: (materials) {
                        return DropdownButtonFormField<String?>(
                          key: ValueKey('material-${element.id}'),
                          initialValue: _selectedMaterialId,
                          decoration: const InputDecoration(labelText: 'Material'),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('None')),
                            for (final m in materials) DropdownMenuItem<String?>(value: m.id, child: Text(m.name)),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedMaterialId = value);
                          },
                        );
                      },
                      loading: () => const Text('Loading materials...'),
                      error: (err, stack) => Text('Materials error: $err'),
                    ),
                    const SizedBox(height: 8),
                    if (element.type == model.ElementType.beam || element.type == model.ElementType.column) ...[
                      TextField(
                        controller: _widthController,
                        decoration: const InputDecoration(labelText: 'Width'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                      TextField(
                        controller: _heightController,
                        decoration: const InputDecoration(labelText: 'Height'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ],
                    if (element.type == model.ElementType.wall) ...[
                      TextField(
                        controller: _thicknessController,
                        decoration: const InputDecoration(labelText: 'Thickness'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                      TextField(
                        controller: _heightController,
                        decoration: const InputDecoration(labelText: 'Height'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ],
                    TextField(
                      controller: _remarksController,
                      decoration: const InputDecoration(labelText: 'Remarks'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        if (_selectedSectionId != null) {
                          final sections = await ref.read(sectionsProvider(widget.projectId).future);
                          final selected = sections.where((s) => s.id == _selectedSectionId).toList();
                          if (selected.isNotEmpty && selected.first.category != _elementCategory(element.type)) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Section category does not match element type')),
                              );
                            }
                            return;
                          }
                        }

                        final updated = element.copyWith(
                          tag: _tagController.text.trim().isEmpty ? null : _tagController.text.trim(),
                          remarks: _remarksController.text.trim().isEmpty ? null : _remarksController.text.trim(),
                          section: _selectedSectionId,
                          material: _selectedMaterialId,
                          width: _parseNullableNumber(_widthController.text),
                          height: _parseNullableNumber(_heightController.text),
                          thickness: _parseNullableNumber(_thicknessController.text),
                        );

                        await ref.read(historyProvider).execute(
                              UpdateElementCommand(
                                ref.read(elementRepositoryProvider),
                                widget.projectId,
                                element,
                                updated,
                              ),
                            );
                        _boundElementId = null;
                        _bindElement(updated);
                      },
                      child: const Text('Save Properties'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await ref.read(historyProvider).execute(
                              DeleteElementCommand(
                                ref.read(elementRepositoryProvider),
                                widget.projectId,
                                element,
                              ),
                            );
                        ref.read(selectionProvider.notifier).clear();
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete Element'),
                    ),
                  ],
                ),
              );
            }

            _clearBoundElement();

            if (selection.elementIds.length > 1) {
              return ListTile(
                title: const Text('Properties'),
                subtitle: Text('${selection.elementIds.length} elements selected'),
              );
            }

            final filter = ref.watch(elementFilterProvider);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Beams'),
                        selected: filter.contains(model.ElementType.beam),
                        onSelected: (value) {
                          final next = {...filter};
                          value ? next.add(model.ElementType.beam) : next.remove(model.ElementType.beam);
                          ref.read(elementFilterProvider.notifier).state = next;
                        },
                      ),
                      FilterChip(
                        label: const Text('Columns'),
                        selected: filter.contains(model.ElementType.column),
                        onSelected: (value) {
                          final next = {...filter};
                          value ? next.add(model.ElementType.column) : next.remove(model.ElementType.column);
                          ref.read(elementFilterProvider.notifier).state = next;
                        },
                      ),
                      FilterChip(
                        label: const Text('Walls'),
                        selected: filter.contains(model.ElementType.wall),
                        onSelected: (value) {
                          final next = {...filter};
                          value ? next.add(model.ElementType.wall) : next.remove(model.ElementType.wall);
                          ref.read(elementFilterProvider.notifier).state = next;
                        },
                      ),
                    ],
                  ),
                ),
                ListTile(
                  title: const Text('Properties'),
                  subtitle: const Text('Select a node or element'),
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
