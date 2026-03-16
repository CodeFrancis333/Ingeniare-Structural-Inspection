import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/level.dart';
import 'level_repository.dart';

class DriftLevelRepository implements LevelRepository {
  DriftLevelRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Level>> watchLevels(String projectId) {
    return _db.watchLevels(projectId).map((rows) {
      return rows.map(_mapRow).toList(growable: false);
    });
  }

  @override
  Future<void> create(Level level, String projectId) {
    return _db.insertLevel(_toCompanion(level, projectId));
  }

  Level _mapRow(LevelRow row) {
    return Level(
      id: row.id,
      name: row.name,
      elevation: row.elevation,
      sortOrder: row.sortOrder,
    );
  }

  LevelsCompanion _toCompanion(Level level, String projectId) {
    return LevelsCompanion(
      id: Value(level.id),
      projectId: Value(projectId),
      name: Value(level.name),
      elevation: Value(level.elevation),
      sortOrder: Value(level.sortOrder),
    );
  }
}
