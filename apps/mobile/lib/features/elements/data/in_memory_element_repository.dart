import 'dart:async';

import '../domain/element.dart';
import 'element_repository.dart';

class InMemoryElementRepository implements ElementRepository {
  final List<_ElementRow> _rows = <_ElementRow>[];
  final StreamController<List<Element>> _controller = StreamController.broadcast();

  @override
  Stream<List<Element>> watchElements(String projectId, String levelId) async* {
    yield _rows
        .where((r) => r.projectId == projectId && r.element.levelId == levelId)
        .map((r) => r.element)
        .toList(growable: false);
    yield* _controller.stream.map((elements) {
      return elements.where((e) => e.levelId == levelId).toList(growable: false);
    });
  }

  @override
  Future<void> create(Element element, String projectId) async {
    _rows.add(_ElementRow(projectId: projectId, element: element));
    _controller.add(_rows.map((r) => r.element).toList(growable: false));
  }

  @override
  Future<void> update(Element element, String projectId) async {
    final index = _rows.indexWhere((r) => r.projectId == projectId && r.element.id == element.id);
    if (index == -1) return;
    _rows[index] = _ElementRow(projectId: projectId, element: element);
    _controller.add(_rows.map((r) => r.element).toList(growable: false));
  }

  @override
  Future<void> delete(String id, String projectId) async {
    _rows.removeWhere((r) => r.projectId == projectId && r.element.id == id);
    _controller.add(_rows.map((r) => r.element).toList(growable: false));
  }
}

class _ElementRow {
  _ElementRow({required this.projectId, required this.element});

  final String projectId;
  final Element element;
}
