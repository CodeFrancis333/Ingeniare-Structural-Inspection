import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../domain/project.dart';

class NewProjectScreen extends ConsumerStatefulWidget {
  const NewProjectScreen({super.key});

  @override
  ConsumerState<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends ConsumerState<NewProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _clientController = TextEditingController();
  final _structureTypeController = TextEditingController();

  String _units = 'Metric';

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _clientController.dispose();
    _structureTypeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final now = DateTime.now();
    final project = Project(
      id: now.microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
      client: _clientController.text.trim().isEmpty ? null : _clientController.text.trim(),
      structureType:
          _structureTypeController.text.trim().isEmpty ? null : _structureTypeController.text.trim(),
      units: _units,
      createdAt: now,
      updatedAt: now,
      activeLevelId: null,
    );

    await ref.read(projectRepositoryProvider).create(project);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Project')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Project Name'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Project name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clientController,
              decoration: const InputDecoration(labelText: 'Client'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _structureTypeController,
              decoration: const InputDecoration(labelText: 'Structure Type'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _units,
              decoration: const InputDecoration(labelText: 'Units'),
              items: const [
                DropdownMenuItem(value: 'Metric', child: Text('Metric')),
                DropdownMenuItem(value: 'Imperial', child: Text('Imperial')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _units = value);
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Create Project'),
            ),
          ],
        ),
      ),
    );
  }
}
