import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/level.dart';
import 'active_level_provider.dart';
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
      await ref.read(levelRepositoryProvider).create(result, projectId);
      ref.read(activeLevelIdProvider(projectId).notifier).state ??= result.id;
      await _persistActiveLevel(ref, result.id);
    }
  }

  Future<void> _persistActiveLevel(WidgetRef ref, String levelId) async {
    final repo = ref.read(projectRepositoryProvider);
    final project = await repo.getById(projectId);
    if (project == null) return;
    await repo.update(project.copyWith(activeLevelId: levelId, updatedAt: DateTime.now()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levelsAsync = ref.watch(levelsProvider(projectId));
    final activeId = ref.watch(activeLevelIdProvider(projectId));

    if (activeId == null) {
      Future.microtask(() async {
        final project = await ref.read(projectRepositoryProvider).getById(projectId);
        if (project?.activeLevelId != null) {
          ref.read(activeLevelIdProvider(projectId).notifier).state = project!.activeLevelId;
        }
      });
    }

    return ExpansionTile(
      title: const Text('Levels'),
      children: [
        levelsAsync.when(
          data: (levels) {
            if (levels.isEmpty) {
              return const ListTile(
                dense: true,
                title: Text('No levels yet'),
              );
            }

            final currentActive = activeId ?? levels.first.id;
            if (activeId == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                ref.read(activeLevelIdProvider(projectId).notifier).state = currentActive;
                _persistActiveLevel(ref, currentActive);
              });
            }

            return Column(
              children: [
                for (final level in levels)
                  ListTile(
                    dense: true,
                    title: Text(level.name),
                    subtitle: Text('Elevation: ${level.elevation.toStringAsFixed(2)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (currentActive == level.id)
                          const Icon(Icons.visibility, color: Colors.blueGrey)
                        else
                          IconButton(
                            tooltip: 'Set Active',
                            icon: const Icon(Icons.visibility_outlined, color: Colors.black26),
                            onPressed: () async {
                              ref.read(activeLevelIdProvider(projectId).notifier).state = level.id;
                              await _persistActiveLevel(ref, level.id);
                            },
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
