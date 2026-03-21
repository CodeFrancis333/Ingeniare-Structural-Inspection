import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../files/export_button.dart';
import '../../files/import_button.dart';
import 'project_providers.dart';

class ProjectDashboardScreen extends ConsumerWidget {
  const ProjectDashboardScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectAsync = ref.watch(projectByIdProvider(projectId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Project Dashboard'),
        actions: [
          ImportButton(projectId: projectId),
          ExportButton(projectId: projectId),
          const SizedBox(width: 8),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6F2EA), Color(0xFFECEFE7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: projectAsync.when(
            data: (project) {
              if (project == null) {
                return const Center(child: Text('Project not found'));
              }

              final infoRows = <_InfoItem>[
                _InfoItem('Location', project.location ?? 'Not set'),
                _InfoItem('Client', project.client ?? 'Not set'),
                _InfoItem('Structure', project.structureType ?? 'Not set'),
                _InfoItem('Units', project.units),
                _InfoItem('Created', _dateLabel(project.createdAt)),
                _InfoItem('Updated', _dateLabel(project.updatedAt)),
              ];

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _DashboardHero(
                    title: project.name,
                    subtitle: project.structureType ?? 'Structural inspection project',
                    onOpenWorkspace: () => context.go('/project/$projectId/workspace'),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: 440,
                        child: _SurfaceCard(
                          title: 'Project Information',
                          child: Column(
                            children: [
                              for (final item in infoRows) _InfoRow(item: item),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 440,
                        child: _SurfaceCard(
                          title: 'Workflow',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              _WorkflowTile(
                                title: '1. Set levels and grids',
                                subtitle: 'Use the workspace side panels to establish the drafting reference frame.',
                              ),
                              _WorkflowTile(
                                title: '2. Place nodes and members',
                                subtitle: 'Snap to grid intersections, extrude nodes to columns, and connect nodes with members.',
                              ),
                              _WorkflowTile(
                                title: '3. Attach inspections and export',
                                subtitle: 'Record observations, attach photos, then package the project as `.smod`.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Failed to load project: $error')),
          ),
        ),
      ),
    );
  }

  static String _dateLabel(DateTime value) {
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.title,
    required this.subtitle,
    required this.onOpenWorkspace,
  });

  final String title;
  final String subtitle;
  final VoidCallback onOpenWorkspace;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              colors: [Color(0xFFF7F4EE), Color(0xFFE6ECE6), Color(0xFFF0D9B6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: const Color(0xFFD1DBD7)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: onOpenWorkspace,
                icon: const Icon(Icons.space_dashboard_outlined),
                label: const Text('Open Workspace'),
              ),
            ],
          ),
        ),
        const Positioned(
          right: 22,
          top: 18,
          child: _Orb(size: 72, color: Color(0x55FFFFFF)),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFD9E1DE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoItem {
  const _InfoItem(this.label, this.value);

  final String label;
  final String value;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(item.label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(item.value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

class _WorkflowTile extends StatelessWidget {
  const _WorkflowTile({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE3DE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}
