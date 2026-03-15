import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import 'widgets/project_card.dart';

class ProjectBrowserScreen extends ConsumerWidget {
  const ProjectBrowserScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete project?'),
          content: const Text('This will remove the project from this device.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        );
      },
    );
    if (confirmed == true) {
      await ref.read(projectRepositoryProvider).delete(id);
    }
  }

  Future<void> _renameProject(BuildContext context, WidgetRef ref, String id, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename project'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Project name'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (updated == null || updated.isEmpty) return;

    final repo = ref.read(projectRepositoryProvider);
    final existing = await repo.getById(id);
    if (existing == null) return;

    await repo.update(existing.copyWith(name: updated, updatedAt: DateTime.now()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/project/new'),
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
      body: projectsAsync.when(
        data: (projects) {
          if (projects.isEmpty) {
            return const Center(child: Text('No projects yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              return ProjectCard(
                project: project,
                onTap: () => context.push('/project/${project.id}'),
                onDuplicate: () async {
                  await ref.read(projectRepositoryProvider).duplicate(project);
                },
                onRename: () => _renameProject(context, ref, project.id, project.name),
                onDelete: () => _confirmDelete(context, ref, project.id),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
