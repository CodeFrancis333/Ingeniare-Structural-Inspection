import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/grid_line.dart';
import 'grids_provider.dart';

class GridsPanel extends ConsumerWidget {
  final String projectId;

  const GridsPanel({super.key, required this.projectId});

  Future<void> _addGridLine(BuildContext context, WidgetRef ref) async {
    GridAxisType axisType = GridAxisType.horizontal;
    final labelController = TextEditingController();
    final positionController = TextEditingController();

    final result = await showDialog<GridLine>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Grid Line'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<GridAxisType>(
                value: axisType,
                decoration: const InputDecoration(labelText: 'Axis Type'),
                items: const [
                  DropdownMenuItem(value: GridAxisType.horizontal, child: Text('Horizontal')),
                  DropdownMenuItem(value: GridAxisType.vertical, child: Text('Vertical')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  axisType = value;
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
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  axisType: axisType,
                  label: label,
                  position: position,
                );
                Navigator.pop(context, line);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      ref.read(gridLinesProvider(projectId).notifier).add(result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(gridLinesProvider(projectId));

    return ExpansionTile(
      title: const Text('Grid Lines'),
      children: [
        for (final line in lines)
          ListTile(
            dense: true,
            title: Text('${line.label} (${line.axisType.name})'),
            subtitle: Text('Position: ${line.position.toStringAsFixed(2)}'),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addGridLine(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Add Grid Line'),
          ),
        ),
      ],
    );
  }
}
