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
}
