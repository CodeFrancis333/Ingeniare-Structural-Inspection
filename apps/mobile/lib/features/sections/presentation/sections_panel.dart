import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../materials/presentation/materials_provider.dart';
import '../../sections/domain/section.dart';
import 'sections_provider.dart';

class SectionsPanel extends ConsumerWidget {
  final String projectId;

  const SectionsPanel({super.key, required this.projectId});

  Future<void> _addSection(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final widthController = TextEditingController();
    final depthController = TextEditingController();
    String category = 'beam';
    String? materialId;

    final materials = await ref.read(materialsProvider(projectId).future);
    if (materials.isNotEmpty) {
      materialId = materials.first.id;
    }

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Section'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'beam', child: Text('Beam')),
                    DropdownMenuItem(value: 'column', child: Text('Column')),
                    DropdownMenuItem(value: 'wall', child: Text('Wall')),
                    DropdownMenuItem(value: 'slab', child: Text('Slab')),
                  ],
                  onChanged: (value) {
                    if (value != null) category = value;
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: materialId,
                  decoration: const InputDecoration(labelText: 'Material'),
                  items: [
                    for (final m in materials)
                      DropdownMenuItem(value: m.id, child: Text(m.name)),
                  ],
                  onChanged: (value) => materialId = value,
                ),
                TextField(
                  controller: widthController,
                  decoration: const InputDecoration(labelText: 'Width'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                TextField(
                  controller: depthController,
                  decoration: const InputDecoration(labelText: 'Depth'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
          ],
        );
      },
    );

    if (confirmed != true || materialId == null) return;

    final section = Section(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: nameController.text.trim().isEmpty ? 'Section' : nameController.text.trim(),
      category: category,
      materialId: materialId!,
      width: double.tryParse(widthController.text.trim()),
      depth: double.tryParse(depthController.text.trim()),
    );

    await ref.read(sectionRepositoryProvider).create(section, projectId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(projectId));

    return ExpansionTile(
      title: const Text('Section Library'),
      children: [
        sectionsAsync.when(
          data: (sections) {
            if (sections.isEmpty) {
              return const ListTile(title: Text('No sections yet'));
            }
            return Column(
              children: [
                for (final section in sections)
                  ListTile(
                    dense: true,
                    title: Text(section.name),
                    subtitle: Text('${section.category} • ${section.width ?? '-'}x${section.depth ?? '-'}'),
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
          onPressed: () => _addSection(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Add Section'),
        ),
      ],
    );
  }
}
