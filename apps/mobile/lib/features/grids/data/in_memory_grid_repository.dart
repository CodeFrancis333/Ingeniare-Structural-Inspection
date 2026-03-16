import 'dart:async';

import '../domain/grid_line.dart';
import 'grid_repository.dart';

class InMemoryGridRepository implements GridRepository {
  InMemoryGridRepository({List<GridLine>? seed}) {
    if (seed != null) {
      _lines.addAll(seed);
    }
  }

  final List<GridLine> _lines = <GridLine>[];
  final StreamController<List<GridLine>> _controller = StreamController.broadcast();

  @override
  Stream<List<GridLine>> watchGridLines(String projectId, String? levelId) async* {
    yield _lines
        .where((l) => levelId == null || l.levelId == null || l.levelId == levelId)
        .toList(growable: false);
    yield* _controller.stream.map((lines) {
      return lines
          .where((l) => levelId == null || l.levelId == null || l.levelId == levelId)
          .toList(growable: false);
    });
  }

  @override
  Future<void> create(GridLine line, String projectId) async {
    _lines.add(line);
    _controller.add(List<GridLine>.unmodifiable(_lines));
  }

  @override
  Future<void> update(GridLine line, String projectId) async {
    final index = _lines.indexWhere((l) => l.id == line.id);
    if (index == -1) return;
    _lines[index] = line;
    _controller.add(List<GridLine>.unmodifiable(_lines));
  }

  @override
  Future<void> delete(String id, String projectId) async {
    _lines.removeWhere((l) => l.id == id);
    _controller.add(List<GridLine>.unmodifiable(_lines));
  }
}
