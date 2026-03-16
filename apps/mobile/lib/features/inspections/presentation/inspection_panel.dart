import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../canvas/presentation/selection_provider.dart';
import '../domain/inspection.dart';
import 'inspections_provider.dart';

class InspectionPanel extends ConsumerStatefulWidget {
  final String projectId;

  const InspectionPanel({super.key, required this.projectId});

  @override
  ConsumerState<InspectionPanel> createState() => _InspectionPanelState();
}

class _InspectionPanelState extends ConsumerState<InspectionPanel> {
  final _conditionController = TextEditingController();
  final _severityController = TextEditingController();
  final _notesController = TextEditingController();
  String? _photoPath;

  @override
  void dispose() {
    _conditionController.dispose();
    _severityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.isNotEmpty) {
      setState(() => _photoPath = result.files.single.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final selection = ref.watch(selectionProvider);
    final elementId = selection.singleElementId;

    if (activeLevelId == null || elementId == null) {
      return const ListTile(
        title: Text('Inspection'),
        subtitle: Text('Select an element to add inspection'),
      );
    }

    final inspectionsAsync = ref.watch(
      inspectionsProvider(InspectionQuery(projectId: widget.projectId, elementId: elementId)),
    );

    return inspectionsAsync.when(
      data: (inspections) {
        final existing = inspections.isNotEmpty ? inspections.first : null;
        if (existing != null) {
          _conditionController.text = existing.condition;
          _severityController.text = existing.severity;
          _notesController.text = existing.notes;
          _photoPath ??= existing.photoPath;
        }

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Inspection', style: TextStyle(fontWeight: FontWeight.w600)),
              TextField(
                controller: _conditionController,
                decoration: const InputDecoration(labelText: 'Condition'),
              ),
              TextField(
                controller: _severityController,
                decoration: const InputDecoration(labelText: 'Severity'),
              ),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Notes'),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(Icons.photo),
                    label: const Text('Attach Photo'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_photoPath ?? 'No photo selected')),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final inspection = Inspection(
                    id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                    elementId: elementId,
                    condition: _conditionController.text.trim(),
                    severity: _severityController.text.trim(),
                    notes: _notesController.text.trim(),
                    photoPath: _photoPath,
                  );
                  await ref.read(inspectionRepositoryProvider).upsert(inspection, widget.projectId);
                },
                child: const Text('Save Inspection'),
              ),
            ],
          ),
        );
      },
      loading: () => const ListTile(title: Text('Inspection'), subtitle: Text('Loading...')),
      error: (err, stack) => ListTile(title: const Text('Inspection'), subtitle: Text('Error')),
    );
  }
}
