import '../domain/grid_line.dart';

abstract class GridRepository {
  Stream<List<GridLine>> watchGridLines(String projectId, String? levelId);
  Future<void> create(GridLine line, String projectId);
  Future<void> update(GridLine line, String projectId);
  Future<void> delete(String id, String projectId);
}
