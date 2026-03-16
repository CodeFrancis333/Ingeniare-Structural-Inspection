import '../domain/level.dart';

abstract class LevelRepository {
  Stream<List<Level>> watchLevels(String projectId);
  Future<void> create(Level level, String projectId);
}
