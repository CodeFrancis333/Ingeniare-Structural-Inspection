import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../domain/project.dart';
import 'project_providers.dart';

class ProjectDashboardScreen extends ConsumerWidget {
  final String projectId;

  const ProjectDashboardScreen({super.key, required this.projectId});

  Future<void> _editProject(BuildContext context, WidgetRef ref, Project project) async {
    final nameController = TextEditingController(text: project.name);
    final locationController = TextEditingController(text: project.location ?? '');
    final clientController = TextEditingController(text: project.client ?? '');
    final structureController = TextEditingController(text: project.structureType ?? '');
    String units = project.units;

    final updated = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Project'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Project Name'),
                ),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                TextField(
                  controller: clientController,
                  decoration: const InputDecoration(labelText: 'Client'),
                ),
                TextField(
                  controller: structureController,
                  decoration: const InputDecoration(labelText: 'Structure Type'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: units,
                  decoration: const InputDecoration(labelText: 'Units'),
                  items: const [
                    DropdownMenuItem(value: 'Metric', child: Text('Metric')),
                    DropdownMenuItem(value: 'Imperial', child: Text('Imperial')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    units = value;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        );
      },
    );

    if (updated != true) return;

    final repo = ref.read(projectRepositoryProvider);
    final updatedProject = project.copyWith(
      name: nameController.text.trim().isEmpty ? project.name : nameController.text.trim(),
      location: locationController.text.trim().isEmpty ? null : locationController.text.trim(),
      client: clientController.text.trim().isEmpty ? null : clientController.text.trim(),
      structureType: structureController.text.trim().isEmpty ? null : structureController.text.trim(),
      units: units,
      updatedAt: DateTime.now(),
    );
    await repo.update(updatedProject);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectAsync = ref.watch(projectByIdProvider(projectId));

    return projectAsync.when(
      data: (project) {
        if (project == null) {
          return const Scaffold(
            body: Center(child: Text('Project not found')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(project.name),
            actions: [
              IconButton(
                onPressed: () => _editProject(context, ref, project),
                icon: const Icon(Icons.edit),
                tooltip: 'Edit project',
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Location: ${project.location ?? '-'}'),
              const SizedBox(height: 8),
              Text('Client: ${project.client ?? '-'}'),
              const SizedBox(height: 8),
              Text('Structure Type: ${project.structureType ?? '-'}'),
              const SizedBox(height: 8),
              Text('Units: ${project.units}'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.push('/project/${project.id}/workspace'),
                child: const Text('Open Modelling Workspace'),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => Scaffold(
        body: Center(child: Text('Error: $err')),
      ),
    );
  }
}
