import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../levels/presentation/levels_provider.dart';
import '../domain/grid_line.dart';
import 'grids_provider.dart';

class GridsPanel extends ConsumerWidget {
  final String projectId;

  const GridsPanel({super.key, required this.projectId});

  Future<GridLine?> _showGridLineDialog({
    required BuildContext context,
    required WidgetRef ref,
    GridLine? existing,
  }) async {
    GridAxisType axisType = GridAxisType.horizontal;
    final labelController = TextEditingController();
    final positionController = TextEditingController();
    final activeLevelId = ref.read(activeLevelIdProvider(projectId));
    bool isGlobal = false;

    if (existing != null) {
      axisType = existing.axisType;
      labelController.text = existing.label;
      positionController.text = existing.position.toString();
      isGlobal = existing.levelId == null;
    }

    final result = await showDialog<GridLine>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Grid Line' : 'Edit Grid Line'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Apply to all levels'),
                    value: isGlobal,
                    onChanged: (value) {
                      setState(() => isGlobal = value);
                    },
                  ),
                  DropdownButtonFormField<GridAxisType>(
                    initialValue: axisType,
                    decoration: const InputDecoration(labelText: 'Axis Type'),
                    items: const [
                      DropdownMenuItem(value: GridAxisType.horizontal, child: Text('Horizontal')),
                      DropdownMenuItem(value: GridAxisType.vertical, child: Text('Vertical')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => axisType = value);
                    },
                  ),
                  TextField(
                    controller: labelController,
                    decoration: const InputDecoration(labelText: 'Label'),
                  ),
                  TextField(
                    controller: positionController,
                    decoration: const InputDecoration(labelText: 'Position'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                FilledButton(
                  onPressed: () {
                    final label = labelController.text.trim();
                    if (label.isEmpty) return;
                    final position = double.tryParse(positionController.text.trim()) ?? 0.0;
                    final line = GridLine(
                      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                      axisType: axisType,
                      label: label,
                      position: position,
                      levelId: isGlobal ? null : activeLevelId,
                    );
                    Navigator.pop(context, line);
                  },
                  child: Text(existing == null ? 'Add' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    return result;
  }

  Future<void> _addGridLine(BuildContext context, WidgetRef ref) async {
    final result = await _showGridLineDialog(context: context, ref: ref);
    if (result == null) return;
    await ref.read(gridRepositoryProvider).create(result, projectId);
  }

  Future<void> _editGridLine(BuildContext context, WidgetRef ref, GridLine line) async {
    final result = await _showGridLineDialog(context: context, ref: ref, existing: line);
    if (result == null) return;
    await ref.read(gridRepositoryProvider).update(result, projectId);
  }

  Future<void> _deleteGridLine(BuildContext context, WidgetRef ref, GridLine line) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Grid Line'),
        content: Text('Delete grid line ${line.label}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(gridRepositoryProvider).delete(line.id, projectId);
  }

  Future<void> _addSpacedLines(BuildContext context, WidgetRef ref) async {
    GridAxisType axisType = GridAxisType.horizontal;
    final countController = TextEditingController(text: '5');
    final spacingController = TextEditingController(text: '3');
    final startLabelController = TextEditingController(text: axisType == GridAxisType.vertical ? 'A' : '1');
    final activeLevelId = ref.read(activeLevelIdProvider(projectId));
    bool isGlobal = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Spaced Grid Lines'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Apply to all levels'),
                    value: isGlobal,
                    onChanged: (value) => setState(() => isGlobal = value),
                  ),
                  DropdownButtonFormField<GridAxisType>(
                    initialValue: axisType,
                    decoration: const InputDecoration(labelText: 'Axis Type'),
                    items: const [
                      DropdownMenuItem(value: GridAxisType.horizontal, child: Text('Horizontal')),
                      DropdownMenuItem(value: GridAxisType.vertical, child: Text('Vertical')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        axisType = value;
                        startLabelController.text = axisType == GridAxisType.vertical ? 'A' : '1';
                      });
                    },
                  ),
                  TextField(
                    controller: countController,
                    decoration: const InputDecoration(labelText: 'Count'),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: spacingController,
                    decoration: const InputDecoration(labelText: 'Spacing'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  TextField(
                    controller: startLabelController,
                    decoration: const InputDecoration(labelText: 'Start Label'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    final count = int.tryParse(countController.text.trim()) ?? 0;
    final spacing = double.tryParse(spacingController.text.trim()) ?? 0.0;
    final startLabel = startLabelController.text.trim();

    if (count <= 0 || spacing <= 0) return;

    for (var i = 0; i < count; i++) {
      final label = axisType == GridAxisType.vertical
          ? _alphaLabel(startLabel, i)
          : _numericLabel(startLabel, i);
      final position = i * spacing;
      final line = GridLine(
        id: DateTime.now().microsecondsSinceEpoch.toString() + i.toString(),
        axisType: axisType,
        label: label,
        position: position,
        levelId: isGlobal ? null : activeLevelId,
      );
      await ref.read(gridRepositoryProvider).create(line, projectId);
    }
  }

  String _alphaLabel(String start, int offset) {
    final base = start.isEmpty ? 'A' : start.toUpperCase();
    final code = base.codeUnitAt(0) - 65 + offset;
    return String.fromCharCode(65 + (code % 26));
  }

  String _numericLabel(String start, int offset) {
    final base = int.tryParse(start) ?? 1;
    return (base + offset).toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(gridLinesProvider(projectId));
    final levelsAsync = ref.watch(levelsProvider(projectId));
    final activeLevelId = ref.watch(activeLevelIdProvider(projectId));

    return ExpansionTile(
      title: const Text('Grid Lines'),
      children: [
        if (activeLevelId != null)
          levelsAsync.when(
            data: (levels) {
              if (levels.isEmpty) {
                return const SizedBox.shrink();
              }
              final active = levels.firstWhere(
                (l) => l.id == activeLevelId,
                orElse: () => levels.first,
              );
              return ListTile(
                dense: true,
                title: const Text('Active Level'),
                subtitle: Text(active.name),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        linesAsync.when(
          data: (lines) {
            if (lines.isEmpty) {
              return const ListTile(
                dense: true,
                title: Text('No grid lines yet'),
              );
            }
            return Column(
              children: [
                for (final line in lines)
                  ListTile(
                    dense: true,
                    title: Text('${line.label} (${line.axisType.name})'),
                    subtitle: Text(
                      line.levelId == null
                          ? 'Position: ${line.position.toStringAsFixed(2)} • Global'
                          : 'Position: ${line.position.toStringAsFixed(2)} • Level',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editGridLine(context, ref, line),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteGridLine(context, ref, line),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
          error: (err, stack) => ListTile(
            dense: true,
            title: Text('Error: $err'),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => _addGridLine(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Add Grid Line'),
              ),
              TextButton.icon(
                onPressed: () => _addSpacedLines(context, ref),
                icon: const Icon(Icons.auto_fix_high),
                label: const Text('Add Spaced Lines'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
