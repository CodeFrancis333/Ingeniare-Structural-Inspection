import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/providers.dart';
import '../../canvas/domain/commands.dart';
import '../../canvas/presentation/history_provider.dart';
import '../../canvas/presentation/selection_provider.dart';
import '../../files/smod_paths.dart';
import '../../levels/presentation/active_level_provider.dart';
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
  String? _boundElementId;
  String? _boundInspectionId;

  void _clearBoundInspection() {
    _boundElementId = null;
    _boundInspectionId = null;
    _conditionController.clear();
    _severityController.clear();
    _notesController.clear();
    _photoPath = null;
  }

  void _bindInspection(String elementId, Inspection? inspection) {
    final inspectionId = inspection?.id;
    if (_boundElementId == elementId && _boundInspectionId == inspectionId) return;
    _boundElementId = elementId;
    _boundInspectionId = inspectionId;
    _conditionController.text = inspection?.condition ?? '';
    _severityController.text = inspection?.severity ?? '';
    _notesController.text = inspection?.notes ?? '';
    _photoPath = inspection?.photoPath;
  }

  Future<void> _pickPhoto(String elementId) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.isEmpty) return;

    final sourcePath = result.files.single.path;
    final bytes = result.files.single.bytes;
    if (sourcePath == null && bytes == null) return;

    final attachmentsDir = await projectAttachmentsDirectory(widget.projectId);
    final extension = sourcePath != null ? p.extension(sourcePath) : '.jpg';
    final fileName = '${elementId}_${DateTime.now().microsecondsSinceEpoch}$extension';
    final localFile = File(p.join(attachmentsDir.path, fileName));

    if (bytes != null) {
      await localFile.writeAsBytes(bytes, flush: true);
    } else if (sourcePath != null) {
      await File(sourcePath).copy(localFile.path);
    }

    setState(() => _photoPath = localFile.path);
  }

  @override
  void dispose() {
    _conditionController.dispose();
    _severityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));
    final selection = ref.watch(selectionProvider);
    final elementId = selection.singleElementId;

    if (activeLevelId == null || elementId == null) {
      _clearBoundInspection();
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
        _bindInspection(elementId, existing);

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
                    onPressed: () => _pickPhoto(elementId),
                    icon: const Icon(Icons.photo),
                    label: const Text('Attach Photo'),
                  ),
                  if (_photoPath != null && _photoPath!.isNotEmpty)
                    IconButton(
                      tooltip: 'Remove photo',
                      onPressed: () => setState(() => _photoPath = null),
                      icon: const Icon(Icons.close),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _photoPath == null || _photoPath!.isEmpty ? 'No photo selected' : p.basename(_photoPath!),
                    ),
                  ),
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
                  await ref.read(historyProvider).execute(
                        UpsertInspectionCommand(
                          ref.read(inspectionRepositoryProvider),
                          widget.projectId,
                          inspection,
                          before: existing,
                        ),
                      );
                  _bindInspection(elementId, inspection);
                },
                child: const Text('Save Inspection'),
              ),
            ],
          ),
        );
      },
      loading: () => const ListTile(title: Text('Inspection'), subtitle: Text('Loading...')),
      error: (err, stack) => ListTile(title: const Text('Inspection'), subtitle: Text('Error: $err')),
    );
  }
}
