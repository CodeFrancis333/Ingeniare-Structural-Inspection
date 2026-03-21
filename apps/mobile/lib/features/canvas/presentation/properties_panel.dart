import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/undo/undo_command.dart';
import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../grids/domain/grid_line.dart';
import '../../grids/presentation/grids_provider.dart';
import '../../levels/domain/level.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../levels/presentation/levels_provider.dart';
import '../../materials/domain/material.dart' as mat;
import '../../materials/presentation/materials_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../sections/domain/section.dart';
import '../../sections/presentation/sections_provider.dart';
import '../domain/commands.dart';
import '../domain/topology_actions.dart';
import '../domain/tool_mode.dart';
import 'draw_member_draft_provider.dart';
import 'element_filter_provider.dart';
import 'history_provider.dart';
import 'selection_provider.dart';
import 'snap_provider.dart';
import 'tool_mode_provider.dart';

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
  final _betaController = TextEditingController();
  String? _selectedSectionId;
  String? _selectedMaterialId;
  String? _boundElementId;
  String? _boundBatchKey;

  @override
  void dispose() {
    _tagController.dispose();
    _remarksController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _thicknessController.dispose();
    _betaController.dispose();
    super.dispose();
  }

  String _elementTitle(model.ElementType type) {
    switch (type) {
      case model.ElementType.beam:
        return 'Beam';
      case model.ElementType.column:
        return 'Column';
      case model.ElementType.wall:
        return 'Wall';
      case model.ElementType.brace:
        return 'Brace';
      case model.ElementType.footing:
        return 'Footing';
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
      case model.ElementType.brace:
        return 'brace';
      case model.ElementType.footing:
        return 'footing';
    }
  }

  double? _parseNullableNumber(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _parseNumberError(String label, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    if (double.tryParse(trimmed) == null) {
      return '$label must be a valid number.';
    }
    return null;
  }

  String? _positiveError(String label, double? value) {
    if (value != null && value <= 0) {
      return '$label must be greater than 0.';
    }
    return null;
  }

  String? _validateSectionCategory(String category, Section? section) {
    if (section == null) return null;
    if (section.category != category) {
      return 'Selected section does not match the element type.';
    }
    return null;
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

  String _numberLabel(double? value) {
    if (value == null) return '-';
    return value.truncateToDouble() == value ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  String _sectionSummary(Section section) {
    final dims = section.shapeType == 'circular'
        ? 'D ${_numberLabel(section.width)}'
        : '${_numberLabel(section.width)} x ${_numberLabel(section.depth)}';
    final source = section.sectionSource == 'aisc_v16' ? 'AISC ${section.shapeType}' : 'RC ${section.shapeType}';
    return '$source | $dims';
  }

  void _clearBoundElement() {
    _boundElementId = null;
    _boundBatchKey = null;
    _tagController.clear();
    _remarksController.clear();
    _widthController.clear();
    _heightController.clear();
    _thicknessController.clear();
    _betaController.clear();
    _selectedSectionId = null;
    _selectedMaterialId = null;
  }

  void _bindBatchSelection(List<model.Element> elements) {
    final key = elements.map((element) => element.id).toList()..sort();
    final batchKey = key.join('|');
    if (_boundBatchKey == batchKey) return;

    _boundBatchKey = batchKey;
    _boundElementId = null;

    final first = elements.first;
    final sameType = elements.every((element) => element.type == first.type);
    final sameSection = elements.every((element) => element.section == first.section);
    final sameMaterial = elements.every((element) => element.material == first.material);
    final sameRemarks = elements.every((element) => element.remarks == first.remarks);
    final sameBeta = elements.every((element) => element.betaAngle == first.betaAngle);

    _tagController.clear();
    _selectedSectionId = sameSection ? first.section : null;
    _selectedMaterialId = sameMaterial ? first.material : null;
    _remarksController.text = sameRemarks ? (first.remarks ?? '') : '';
    _betaController.text = sameBeta && first.betaAngle != null ? first.betaAngle!.toStringAsFixed(2) : '';

    if (!sameType) {
      _widthController.clear();
      _heightController.clear();
      _thicknessController.clear();
      return;
    }

    final sameWidth = elements.every((element) => element.width == first.width);
    final sameHeight = elements.every((element) => element.height == first.height);
    final sameThickness = elements.every((element) => element.thickness == first.thickness);

    _widthController.text = sameWidth && first.width != null ? first.width!.toStringAsFixed(2) : '';
    _heightController.text = sameHeight && first.height != null ? first.height!.toStringAsFixed(2) : '';
    _thicknessController.text = sameThickness && first.thickness != null ? first.thickness!.toStringAsFixed(2) : '';
  }

  void _bindElement(model.Element element) {
    if (_boundElementId == element.id) return;
    _boundElementId = element.id;
    _tagController.text = element.tag ?? '';
    _remarksController.text = element.remarks ?? '';
    _widthController.text = element.width?.toStringAsFixed(2) ?? '';
    _heightController.text = element.height?.toStringAsFixed(2) ?? '';
    _thicknessController.text = element.thickness?.toStringAsFixed(2) ?? '';
    _betaController.text = element.betaAngle?.toStringAsFixed(2) ?? '';
    _selectedSectionId = element.section;
    _selectedMaterialId = element.material;
  }

  Future<void> _showNodeTransformDialog(
    BuildContext context,
    Node node, {
    required bool duplicate,
    required Level? activeLevel,
    required List<GridLine> gridLines,
    required List<Node> nodes,
    required List<model.Element> elements,
  }) async {
    final dxController = TextEditingController();
    final dyController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(duplicate ? 'Duplicate Node' : 'Translate Node'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dxController,
              decoration: const InputDecoration(labelText: 'dX'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            ),
            TextField(
              controller: dyController,
              decoration: const InputDecoration(labelText: 'dY'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Apply')),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;

    final dxError = _parseNumberError('dX', dxController.text);
    final dyError = _parseNumberError('dY', dyController.text);
    if (dxError != null || dyError != null) {
      _showMessage(context, dxError ?? dyError!);
      return;
    }
    final dx = double.parse(dxController.text.trim().isEmpty ? '0' : dxController.text.trim());
    final dy = double.parse(dyController.text.trim().isEmpty ? '0' : dyController.text.trim());
    if (dx == 0 && dy == 0) {
      _showMessage(context, 'Enter a non-zero offset.');
      return;
    }
    final target = Node(
      id: duplicate ? DateTime.now().microsecondsSinceEpoch.toString() : node.id,
      levelId: node.levelId,
      x: node.x + dx,
      y: node.y + dy,
    );
    if (_hasCoincidentNode(nodes, target, ignoredNodeIds: duplicate ? const <String>{} : {node.id})) {
      _showMessage(context, 'The target position already contains a node.');
      return;
    }

    if (duplicate) {
      final commands = <UndoCommand>[
        DuplicateNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, target),
        ...buildAutoGridCommandsForNodes(
          nodes: [target],
          level: activeLevel,
          existingLines: gridLines,
          gridRepo: ref.read(gridRepositoryProvider),
          projectId: widget.projectId,
        ),
      ];
      await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
      if (!context.mounted) return;
    } else {
      final commands = <UndoCommand>[
        MoveNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, node, target),
        ...buildSplitCommandsForMovedNodes(
          movedNodes: [target],
          elements: elements,
          nodes: nodes,
          elementRepo: ref.read(elementRepositoryProvider),
          projectId: widget.projectId,
        ),
        ...buildAutoGridCommandsForNodes(
          nodes: [target],
          level: activeLevel,
          existingLines: gridLines,
          gridRepo: ref.read(gridRepositoryProvider),
          projectId: widget.projectId,
        ),
      ];
      await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
      if (!context.mounted) return;
      ref.read(selectionProvider.notifier).selectNode(target.id);
    }
  }

  Future<void> _showExtrudeNodeDialog(
    BuildContext context,
    List<Node> selectedNodes,
    List<Section> sections,
    List<mat.Material> materials,
    List<model.Element> elements,
  ) async {
    final betaController = TextEditingController();
    String? sectionId = sections.where((s) => s.category == 'column').firstOrNull?.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final available = sections.where((s) => s.category == 'column').toList(growable: false);
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Extrude Node'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: sectionId,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: [
                    for (final section in available) DropdownMenuItem(value: section.id, child: Text(section.name)),
                  ],
                  onChanged: (value) => setState(() => sectionId = value),
                ),
                TextField(
                  controller: betaController,
                  decoration: const InputDecoration(labelText: 'Beta Angle'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
            ],
          ),
        );
      },
    );
    if (confirmed != true || sectionId == null) return;
    if (!context.mounted) return;

    final section = sections.firstWhere((s) => s.id == sectionId);
    if (section.category != 'column') {
      _showMessage(context, 'Only column sections can be used for extrusion.');
      return;
    }
    final material = materials.where((m) => m.id == section.materialId).firstOrNull;
    final betaText = betaController.text.trim();
    if (betaText.isNotEmpty && double.tryParse(betaText) == null) {
      _showMessage(context, 'Beta angle must be a valid number.');
      return;
    }
    final betaAngle = betaText.isEmpty ? null : double.parse(betaText);
    final duplicateColumnNodes = <String>{
      for (final element in elements)
        if (element.type == model.ElementType.column &&
            selectedNodes.any((node) => node.id == element.startNodeId && element.startNodeId == element.endNodeId))
          element.startNodeId,
    };
    if (duplicateColumnNodes.isNotEmpty) {
      _showMessage(context, 'One or more selected nodes already have a column.');
      return;
    }
    final columnCount = elements.where((e) => e.type == model.ElementType.column).length;
    final commands = <UndoCommand>[
      for (var index = 0; index < selectedNodes.length; index++)
        AddElementCommand(
          ref.read(elementRepositoryProvider),
          widget.projectId,
          model.Element(
            id: '${DateTime.now().microsecondsSinceEpoch}$index',
            levelId: selectedNodes[index].levelId,
            type: model.ElementType.column,
            startNodeId: selectedNodes[index].id,
            endNodeId: selectedNodes[index].id,
            tag: 'C${columnCount + index + 1}',
            remarks: null,
            section: section.id,
            material: material?.id,
            width: section.width,
            height: section.depth,
            thickness: null,
            betaAngle: betaAngle,
          ),
        ),
    ];
    await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
    if (!context.mounted) return;
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(selectionProvider);
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final snapEnabled = ref.watch(snapEnabledProvider);

    if (activeLevelId == null) {
      _clearBoundElement();
      return const ListTile(title: Text('Properties'), subtitle: Text('Select an active level'));
    }

    final nodesAsync = ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final elementsAsync = ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final levelsAsync = ref.watch(levelsProvider(widget.projectId));
    final gridLinesAsync = ref.watch(gridLinesProvider(widget.projectId));
    final sectionsAsync = ref.watch(sectionsProvider(widget.projectId));
    final materialsAsync = ref.watch(materialsProvider(widget.projectId));

    return nodesAsync.when(
      data: (nodes) => elementsAsync.when(
        data: (elements) => levelsAsync.when(
          data: (levels) => gridLinesAsync.when(
            data: (gridLines) => sectionsAsync.when(
          data: (sections) => materialsAsync.when(
            data: (materials) {
              final activeLevel = levels.where((level) => level.id == activeLevelId).firstOrNull;
              if (selection.hasSingleNode) {
                _clearBoundElement();
                final node = nodes.firstWhere(
                  (n) => n.id == selection.singleNodeId,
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
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () => _showNodeTransformDialog(
                            context,
                            node,
                            duplicate: true,
                            activeLevel: activeLevel,
                            gridLines: gridLines,
                            nodes: nodes,
                            elements: elements,
                          ),
                          child: const Text('Replicate'),
                        ),
                        FilledButton.tonal(
                          onPressed: () => _showNodeTransformDialog(
                            context,
                            node,
                            duplicate: false,
                            activeLevel: activeLevel,
                            gridLines: gridLines,
                            nodes: nodes,
                            elements: elements,
                          ),
                          child: const Text('Translate'),
                        ),
                        FilledButton.tonal(
                          onPressed: sections.any((s) => s.category == 'column')
                              ? () => _showExtrudeNodeDialog(context, [node], sections, materials, elements)
                              : null,
                          child: const Text('Extrude Node'),
                        ),
                      ],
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
                        final commands = buildDeleteNodeCommands(
                          nodesToDelete: [node],
                          elements: elements,
                          nodeRepo: ref.read(nodeRepositoryProvider),
                          elementRepo: ref.read(elementRepositoryProvider),
                          projectId: widget.projectId,
                          nodes: nodes,
                        );
                        await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
                        ref.read(selectionProvider.notifier).clear();
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete Node'),
                    ),
                  ],
                );
              }

              if (selection.nodeIds.isNotEmpty && selection.elementIds.isEmpty) {
                _clearBoundElement();
                final selectedNodes = nodes.where((node) => selection.nodeIds.contains(node.id)).toList(growable: false);
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selected Nodes', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text('${selectedNodes.length} nodes selected'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: selectedNodes.length == 2
                                ? () {
                                    ref.read(toolModeProvider.notifier).state = ToolMode.beam;
                                    ref.read(drawMemberDraftProvider.notifier).setNodePair(
                                          startNodeId: selectedNodes.first.id,
                                          endNodeId: selectedNodes.last.id,
                                        );
                                  }
                                : null,
                            child: const Text('Draw Member'),
                          ),
                          FilledButton.tonal(
                            onPressed: sections.any((s) => s.category == 'column')
                                ? () => _showExtrudeNodeDialog(context, selectedNodes, sections, materials, elements)
                                : null,
                            child: Text(selectedNodes.length == 1 ? 'Extrude Node' : 'Extrude Nodes'),
                          ),
                        ],
                      ),
                    ],
                  ),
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
                    betaAngle: null,
                  ),
                );
                if (element.id.isEmpty) {
                  _clearBoundElement();
                  return const ListTile(title: Text('Properties'), subtitle: Text('Element not found'));
                }

                _bindElement(element);
                final allowedSections = sections.where((s) => s.category == _elementCategory(element.type)).toList(growable: false);
                if (_selectedSectionId != null && !allowedSections.any((s) => s.id == _selectedSectionId)) {
                  _selectedSectionId = null;
                }
                final selectedSection = _selectedSectionId == null
                    ? null
                    : allowedSections.where((section) => section.id == _selectedSectionId).firstOrNull;
                final selectedMaterial = _selectedMaterialId == null
                    ? null
                    : materials.where((material) => material.id == _selectedMaterialId).firstOrNull;

                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_elementTitle(element.type), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Start: ${element.startNodeId}'),
                      Text('End: ${element.endNodeId}'),
                      TextField(controller: _tagController, decoration: const InputDecoration(labelText: 'Tag')),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('section-${element.id}'),
                        initialValue: _selectedSectionId,
                        decoration: const InputDecoration(labelText: 'Section'),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('None')),
                          for (final section in allowedSections)
                            DropdownMenuItem<String?>(
                              value: section.id,
                              child: Text('${section.name} | ${_sectionSummary(section)}'),
                            ),
                        ],
                        onChanged: (value) => setState(() => _selectedSectionId = value),
                      ),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('material-${element.id}'),
                        initialValue: _selectedMaterialId,
                        decoration: const InputDecoration(labelText: 'Material'),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('None')),
                          for (final material in materials)
                            DropdownMenuItem<String?>(value: material.id, child: Text(material.name)),
                        ],
                        onChanged: (value) => setState(() => _selectedMaterialId = value),
                      ),
                      if (selectedSection != null) ...[
                        const SizedBox(height: 12),
                        _SectionInfoCard(
                          section: selectedSection,
                          material: selectedMaterial,
                          numberLabel: _numberLabel,
                        ),
                      ],
                      if (element.type != model.ElementType.wall) ...[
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
                        controller: _betaController,
                        decoration: const InputDecoration(labelText: 'Beta Angle'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      ),
                      TextField(
                        controller: _remarksController,
                        decoration: const InputDecoration(labelText: 'Remarks'),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () async {
                          final categoryError = _validateSectionCategory(_elementCategory(element.type), selectedSection);
                          final betaError = _parseNumberError('Beta angle', _betaController.text);
                          final widthError = _parseNumberError('Width', _widthController.text);
                          final heightError = _parseNumberError('Height', _heightController.text);
                          final thicknessError = _parseNumberError('Thickness', _thicknessController.text);
                          final width = _parseNullableNumber(_widthController.text);
                          final height = _parseNullableNumber(_heightController.text);
                          final thickness = _parseNullableNumber(_thicknessController.text);
                          final validationMessage = categoryError ??
                              betaError ??
                              widthError ??
                              heightError ??
                              thicknessError ??
                              (element.type == model.ElementType.wall
                                  ? _positiveError('Thickness', thickness) ?? _positiveError('Height', height)
                                  : _positiveError('Width', width) ?? _positiveError('Height', height));
                          if (validationMessage != null) {
                            _showMessage(context, validationMessage);
                            return;
                          }
                          final updated = element.copyWith(
                            tag: _tagController.text.trim().isEmpty ? null : _tagController.text.trim(),
                            remarks: _remarksController.text.trim().isEmpty ? null : _remarksController.text.trim(),
                            section: _selectedSectionId,
                            material: _selectedMaterialId,
                            width: width,
                            height: height,
                            thickness: thickness,
                            betaAngle: _parseNullableNumber(_betaController.text),
                          );
                          await ref.read(historyProvider).execute(
                                UpdateElementCommand(
                                  ref.read(elementRepositoryProvider),
                                  widget.projectId,
                                  element,
                                  updated,
                                ),
                              );
                          if (!context.mounted) return;
                          _boundElementId = null;
                          _bindElement(updated);
                          if (context.mounted) {
                            _showMessage(context, 'Properties updated.');
                          }
                        },
                        child: const Text('Save Properties'),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await ref.read(historyProvider).execute(
                                DeleteElementCommand(ref.read(elementRepositoryProvider), widget.projectId, element),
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

              if (selection.elementIds.length > 1 && selection.nodeIds.isEmpty) {
                final selectedElements =
                    elements.where((element) => selection.elementIds.contains(element.id)).toList(growable: false);
                if (selectedElements.isEmpty) {
                  _clearBoundElement();
                  return const ListTile(title: Text('Properties'), subtitle: Text('Elements not found'));
                }

                _bindBatchSelection(selectedElements);
                final firstType = selectedElements.first.type;
                final mixedTypes = selectedElements.any((element) => element.type != firstType);
                final allowedSections = mixedTypes
                    ? const <Section>[]
                    : sections.where((s) => s.category == _elementCategory(firstType)).toList(growable: false);
                final batchSection = _selectedSectionId == null
                    ? null
                    : allowedSections.where((section) => section.id == _selectedSectionId).firstOrNull;
                final batchMaterial = _selectedMaterialId == null
                    ? null
                    : materials.where((material) => material.id == _selectedMaterialId).firstOrNull;

                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batch Assignment',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${selectedElements.length} elements selected${mixedTypes ? ' (mixed types)' : ''}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('batch-section-${selection.elementIds.length}-${mixedTypes ? 'mixed' : firstType.name}'),
                        initialValue: _selectedSectionId,
                        decoration: const InputDecoration(labelText: 'Section'),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Clear')),
                          for (final section in allowedSections)
                            DropdownMenuItem<String?>(
                              value: section.id,
                              child: Text('${section.name} | ${_sectionSummary(section)}'),
                            ),
                        ],
                        onChanged: mixedTypes ? null : (value) => setState(() => _selectedSectionId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('batch-material-${selection.elementIds.length}'),
                        initialValue: _selectedMaterialId,
                        decoration: const InputDecoration(labelText: 'Material'),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Clear')),
                          for (final material in materials)
                            DropdownMenuItem<String?>(value: material.id, child: Text(material.name)),
                        ],
                        onChanged: (value) => setState(() => _selectedMaterialId = value),
                      ),
                      if (batchSection != null) ...[
                        const SizedBox(height: 12),
                        _SectionInfoCard(
                          section: batchSection,
                          material: batchMaterial,
                          numberLabel: _numberLabel,
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _betaController,
                        decoration: const InputDecoration(
                          labelText: 'Beta Angle',
                          helperText: 'Leave blank to clear the beta angle for the selection.',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _remarksController,
                        decoration: const InputDecoration(
                          labelText: 'Remarks',
                          helperText: 'Leave blank to clear remarks for the selection.',
                        ),
                        maxLines: 3,
                      ),
                      if (!mixedTypes && firstType != model.ElementType.wall) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _widthController,
                          decoration: const InputDecoration(labelText: 'Width'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _heightController,
                          decoration: const InputDecoration(labelText: 'Height'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ],
                      if (!mixedTypes && firstType == model.ElementType.wall) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _thicknessController,
                          decoration: const InputDecoration(labelText: 'Thickness'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _heightController,
                          decoration: const InputDecoration(labelText: 'Height'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () async {
                          final betaError = _parseNumberError('Beta angle', _betaController.text);
                          final widthError = _parseNumberError('Width', _widthController.text);
                          final heightError = _parseNumberError('Height', _heightController.text);
                          final thicknessError = _parseNumberError('Thickness', _thicknessController.text);
                          final width = _parseNullableNumber(_widthController.text);
                          final height = _parseNullableNumber(_heightController.text);
                          final thickness = _parseNullableNumber(_thicknessController.text);
                          final validationMessage = betaError ??
                              widthError ??
                              heightError ??
                              thicknessError ??
                              (mixedTypes
                                  ? null
                                  : (firstType == model.ElementType.wall
                                      ? _positiveError('Thickness', thickness) ?? _positiveError('Height', height)
                                      : _positiveError('Width', width) ?? _positiveError('Height', height)));
                          if (validationMessage != null) {
                            _showMessage(context, validationMessage);
                            return;
                          }
                          final commands = <UndoCommand>[];
                          for (final element in selectedElements) {
                            if (!mixedTypes && batchSection != null) {
                              final sectionError = _validateSectionCategory(_elementCategory(element.type), batchSection);
                              if (sectionError != null) {
                                _showMessage(context, sectionError);
                                return;
                              }
                            }
                            final updated = element.copyWith(
                              section: mixedTypes ? element.section : _selectedSectionId,
                              material: _selectedMaterialId,
                              remarks: _remarksController.text.trim().isEmpty ? null : _remarksController.text.trim(),
                              betaAngle: _parseNullableNumber(_betaController.text),
                              width: mixedTypes || element.type == model.ElementType.wall
                                  ? element.width
                                  : width,
                              height: mixedTypes ? element.height : height,
                              thickness: mixedTypes || element.type != model.ElementType.wall
                                  ? element.thickness
                                  : thickness,
                            );
                            commands.add(
                              UpdateElementCommand(
                                ref.read(elementRepositoryProvider),
                                widget.projectId,
                                element,
                                updated,
                              ),
                            );
                          }

                          await ref.read(historyProvider).execute(CompositeUndoCommand(commands));
                          if (!context.mounted) return;
                          _boundBatchKey = null;
                          if (context.mounted) {
                            _showMessage(context, 'Batch assignment applied.');
                          }
                        },
                        child: const Text('Apply to Selection'),
                      ),
                    ],
                  ),
                );
              }

              _clearBoundElement();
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
                        FilterChip(
                          label: const Text('Braces'),
                          selected: filter.contains(model.ElementType.brace),
                          onSelected: (value) {
                            final next = {...filter};
                            value ? next.add(model.ElementType.brace) : next.remove(model.ElementType.brace);
                            ref.read(elementFilterProvider.notifier).state = next;
                          },
                        ),
                        FilterChip(
                          label: const Text('Footings'),
                          selected: filter.contains(model.ElementType.footing),
                          onSelected: (value) {
                            final next = {...filter};
                            value ? next.add(model.ElementType.footing) : next.remove(model.ElementType.footing);
                            ref.read(elementFilterProvider.notifier).state = next;
                          },
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    title: const Text('Properties'),
                    subtitle: const Text('Select nodes or elements'),
                    trailing: Switch(
                      value: snapEnabled,
                      onChanged: (value) => ref.read(snapEnabledProvider.notifier).state = value,
                    ),
                  ),
                ],
              );
            },
            loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading materials...')),
            error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
          ),
          loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading sections...')),
          error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
        ),
            loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading grids...')),
            error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
          ),
          loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading levels...')),
          error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
        ),
        loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading...')),
        error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
      ),
      loading: () => const ListTile(title: Text('Properties'), subtitle: Text('Loading...')),
      error: (err, stack) => ListTile(title: const Text('Properties'), subtitle: Text('Error: $err')),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _SectionInfoCard extends StatelessWidget {
  const _SectionInfoCard({
    required this.section,
    required this.material,
    required this.numberLabel,
  });

  final Section section;
  final mat.Material? material;
  final String Function(double?) numberLabel;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      'Source: ${section.sectionSource == 'aisc_v16' ? 'AISC v16' : 'User-defined RC'}',
      'Shape: ${section.shapeType}',
      'Dimensions: ${section.shapeType == 'circular' ? 'D ${numberLabel(section.width)}' : '${numberLabel(section.width)} x ${numberLabel(section.depth)}'}',
      if (section.standardLabel != null && section.standardLabel!.isNotEmpty) 'Standard: ${section.standardLabel}',
      if (material != null) 'Material: ${material!.name}',
      if (section.area != null) 'Area: ${numberLabel(section.area)}',
      if (section.weight != null) 'Weight: ${numberLabel(section.weight)}',
      if (section.units != null && section.units!.isNotEmpty) 'Units: ${section.units}',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD9E1DE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(section.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final detail in details)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(detail, style: Theme.of(context).textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}
