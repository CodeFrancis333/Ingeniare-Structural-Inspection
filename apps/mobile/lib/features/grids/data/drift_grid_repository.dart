import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/grid_line.dart';
import 'grid_repository.dart';

class DriftGridRepository implements GridRepository {
  DriftGridRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<GridLine>> watchGridLines(String projectId, String? levelId) {
    return _db.watchGridLines(projectId, levelId).map((rows) {
      return rows.map(_mapRow).toList(growable: false);
    });
  }

  @override
  Future<void> create(GridLine line, String projectId) {
    return _db.insertGridLine(_toCompanion(line, projectId));
  }

  @override
  Future<void> update(GridLine line, String projectId) {
    return _db.updateGridLine(_toCompanion(line, projectId));
  }

  @override
  Future<void> delete(String id, String projectId) {
    return _db.deleteGridLine(id, projectId);
  }

  GridLine _mapRow(GridLineRow row) {
    return GridLine(
      id: row.id,
      axisType: _axisTypeFromDb(row.axisType),
      label: row.label,
      position: row.position,
      levelId: row.levelId,
    );
  }

  GridLinesCompanion _toCompanion(GridLine line, String projectId) {
    return GridLinesCompanion(
      id: Value(line.id),
      projectId: Value(projectId),
      levelId: Value(line.levelId),
      axisType: Value(line.axisType.name),
      label: Value(line.label),
      position: Value(line.position),
    );
  }

  GridAxisType _axisTypeFromDb(String value) {
    return GridAxisType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => GridAxisType.horizontal,
    );
  }
}
