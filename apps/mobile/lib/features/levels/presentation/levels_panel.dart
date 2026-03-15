import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/level.dart';
import 'levels_provider.dart';

class LevelsPanel extends ConsumerWidget {
  final String projectId;

  const LevelsPanel({super.key, required this.projectId});

  Future<void> _addLevel(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final elevationController = TextEditingController();

    final result = await showDialog<Level>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Level'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Level name'),
              ),
              TextField(
                controller: elevationController,
                decoration: const InputDecoration(labelText: 'Elevation'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final elevation = double.tryParse(elevationController.text.trim()) ?? 0.0;
                if (name.isEmpty) return;
                final level = Level(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  name: name,
                  elevation: elevation,
                  sortOrder: elevation.round(),
                );
                Navigator.pop(context, level);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      ref.read(levelsProvider(projectId).notifier).add(result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levels = ref.watch(levelsProvider(projectId));

    return ExpansionTile(
      title: const Text('Levels'),
      children: [
        for (final level in levels)
          ListTile(
            dense: true,
            title: Text(level.name),
            subtitle: Text('Elevation: ${level.elevation.toStringAsFixed(2)}'),
            trailing: const Icon(Icons.visibility),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addLevel(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Add Level'),
          ),
        ),
      ],
    );
  }
}
