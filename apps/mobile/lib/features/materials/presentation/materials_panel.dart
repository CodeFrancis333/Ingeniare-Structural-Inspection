import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../materials/domain/material.dart' as model;
import 'materials_provider.dart';

class MaterialsPanel extends ConsumerWidget {
  final String projectId;

  const MaterialsPanel({super.key, required this.projectId});

  Future<void> _addMaterial(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final typeController = TextEditingController(text: 'Concrete');
    final gradeController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Material'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: typeController,
                decoration: const InputDecoration(labelText: 'Type'),
              ),
              TextField(
                controller: gradeController,
                decoration: const InputDecoration(labelText: 'Grade'),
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

    if (confirmed != true) return;

    final material = model.Material(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: nameController.text.trim().isEmpty ? 'Material' : nameController.text.trim(),
      type: typeController.text.trim().isEmpty ? 'Concrete' : typeController.text.trim(),
      grade: gradeController.text.trim().isEmpty ? null : gradeController.text.trim(),
    );

    await ref.read(materialRepositoryProvider).create(material, projectId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materialsAsync = ref.watch(materialsProvider(projectId));

    return ExpansionTile(
      title: const Text('Materials'),
      children: [
        materialsAsync.when(
          data: (materials) {
            if (materials.isEmpty) {
              return const ListTile(title: Text('No materials yet'));
            }
            return Column(
              children: [
                for (final material in materials)
                  ListTile(
                    dense: true,
                    title: Text(material.name),
                    subtitle: Text('${material.type}${material.grade != null ? ' • ${material.grade}' : ''}'),
                  ),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
          error: (err, stack) => ListTile(title: Text('Error: $err')),
        ),
        TextButton.icon(
          onPressed: () => _addMaterial(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Add Material'),
        ),
      ],
    );
  }
}
