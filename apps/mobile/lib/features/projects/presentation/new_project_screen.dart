import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../levels/domain/level.dart';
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
  final _unitsController = TextEditingController(text: 'Metric');
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _clientController.dispose();
    _structureTypeController.dispose();
    _unitsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Project')),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6F2EA), Color(0xFFEAEFE7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0xFFD9E1DE)),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Project setup', style: Theme.of(context).textTheme.headlineSmall),
                              const SizedBox(height: 8),
                              Text(
                                'Create the local project record first. A default ground level is seeded so you can enter the workspace immediately.',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(labelText: 'Project name'),
                                validator: (value) => (value == null || value.trim().isEmpty) ? 'Project name is required' : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _locationController,
                                decoration: const InputDecoration(labelText: 'Location'),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _clientController,
                                decoration: const InputDecoration(labelText: 'Client'),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _structureTypeController,
                                decoration: const InputDecoration(labelText: 'Structure type'),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _unitsController,
                                decoration: const InputDecoration(labelText: 'Units'),
                                validator: (value) => (value == null || value.trim().isEmpty) ? 'Units are required' : null,
                              ),
                              const SizedBox(height: 24),
                              Row(
                                children: [
                                  OutlinedButton(
                                    onPressed: _isSaving ? null : () => context.go('/'),
                                    child: const Text('Cancel'),
                                  ),
                                  const SizedBox(width: 12),
                                  FilledButton.icon(
                                    onPressed: _isSaving ? null : _createProject,
                                    icon: _isSaving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.arrow_forward),
                                    label: const Text('Create and Open'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    const Expanded(
                      flex: 4,
                      child: _ProjectSetupNotes(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createProject() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final now = DateTime.now();
    final projectId = now.microsecondsSinceEpoch.toString();
    final levelId = '$projectId-ground';
    final project = Project(
      id: projectId,
      name: _nameController.text.trim(),
      location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
      client: _clientController.text.trim().isEmpty ? null : _clientController.text.trim(),
      structureType: _structureTypeController.text.trim().isEmpty ? null : _structureTypeController.text.trim(),
      units: _unitsController.text.trim(),
      createdAt: now,
      updatedAt: now,
      activeLevelId: levelId,
    );

    await ref.read(projectRepositoryProvider).create(project);
    await ref.read(levelRepositoryProvider).create(
          Level(
            id: levelId,
            name: 'Ground',
            elevation: 0,
            sortOrder: 0,
          ),
          projectId,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);
    context.go('/project/$projectId');
  }
}

class _ProjectSetupNotes extends StatelessWidget {
  const _ProjectSetupNotes();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEDF3F1), Color(0xFFE2EBE7), Color(0xFFF3DEBD)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFD9E1DE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Field-ready defaults', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(
                'The app seeds a Ground level immediately so you can start defining grids, placing nodes, and assigning members without extra setup friction.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 18),
              const _NoteBullet(text: 'Portable local-first project record'),
              const _NoteBullet(text: 'Structured data ready for `.smod` packaging'),
              const _NoteBullet(text: 'Tablet-friendly flow into the modelling workspace'),
            ],
          ),
        ),
        const Positioned(
          right: 18,
          top: 18,
          child: _SideOrb(),
        ),
      ],
    );
  }
}

class _NoteBullet extends StatelessWidget {
  const _NoteBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(top: 4),
            decoration: const BoxDecoration(
              color: Color(0xFFE09B2D),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _SideOrb extends StatelessWidget {
  const _SideOrb();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Color(0x55FFFFFF), Colors.transparent],
        ),
      ),
    );
  }
}
