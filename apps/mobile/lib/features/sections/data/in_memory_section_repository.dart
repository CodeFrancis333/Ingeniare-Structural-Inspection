import 'dart:async';

import '../domain/section.dart';
import 'section_repository.dart';

class InMemorySectionRepository implements SectionRepository {
  final List<_Row> _rows = <_Row>[];
  final StreamController<List<Section>> _controller = StreamController.broadcast();

  @override
  Stream<List<Section>> watchSections(String projectId) async* {
    yield _rows.where((r) => r.projectId == projectId).map((r) => r.section).toList(growable: false);
    yield* _controller.stream.map((items) {
      return items.where((s) => _rows.any((r) => r.projectId == projectId && r.section.id == s.id)).toList();
    });
  }

  @override
  Future<void> create(Section section, String projectId) async {
    _rows.add(_Row(projectId: projectId, section: section));
    _controller.add(_rows.map((r) => r.section).toList(growable: false));
  }
}

class _Row {
  _Row({required this.projectId, required this.section});

  final String projectId;
  final Section section;
}
