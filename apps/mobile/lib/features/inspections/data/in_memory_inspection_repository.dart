import 'dart:async';

import '../domain/inspection.dart';
import 'inspection_repository.dart';

class InMemoryInspectionRepository implements InspectionRepository {
  final List<_Row> _rows = <_Row>[];
  final StreamController<List<Inspection>> _controller = StreamController.broadcast();

  @override
  Stream<List<Inspection>> watchInspections(String projectId, String elementId) async* {
    yield _rows
        .where((r) => r.projectId == projectId && r.inspection.elementId == elementId)
        .map((r) => r.inspection)
        .toList(growable: false);
    yield* _controller.stream.map((items) {
      return items.where((i) => i.elementId == elementId).toList(growable: false);
    });
  }

  @override
  Future<void> upsert(Inspection inspection, String projectId) async {
    final index = _rows.indexWhere((r) => r.projectId == projectId && r.inspection.id == inspection.id);
    if (index >= 0) {
      _rows[index] = _Row(projectId: projectId, inspection: inspection);
    } else {
      _rows.add(_Row(projectId: projectId, inspection: inspection));
    }
    _controller.add(_rows.map((r) => r.inspection).toList(growable: false));
  }

  @override
  Future<void> delete(String id, String projectId) async {
    _rows.removeWhere((r) => r.projectId == projectId && r.inspection.id == id);
    _controller.add(_rows.map((r) => r.inspection).toList(growable: false));
  }
}

class _Row {
  _Row({required this.projectId, required this.inspection});

  final String projectId;
  final Inspection inspection;
}
