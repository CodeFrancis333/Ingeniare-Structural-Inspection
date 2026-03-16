import 'dart:async';

import '../domain/level.dart';
import 'level_repository.dart';

class InMemoryLevelRepository implements LevelRepository {
  InMemoryLevelRepository({List<Level>? seed}) {
    if (seed != null) {
      _levels.addAll(seed);
    }
  }

  final List<Level> _levels = <Level>[];
  final StreamController<List<Level>> _controller = StreamController.broadcast();

  @override
  Stream<List<Level>> watchLevels(String projectId) async* {
    yield List<Level>.unmodifiable(_levels);
    yield* _controller.stream;
  }

  @override
  Future<void> create(Level level, String projectId) async {
    _levels.add(level);
    _levels.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _controller.add(List<Level>.unmodifiable(_levels));
  }
}
