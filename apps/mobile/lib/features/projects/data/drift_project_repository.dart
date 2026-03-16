import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/project.dart';
import 'project_repository.dart';

class DriftProjectRepository implements ProjectRepository {
  DriftProjectRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Project>> watchProjects() {
    return _db.watchProjects().map((rows) {
      return rows.map(_mapRow).toList(growable: false);
    });
  }

  @override
  Future<Project?> getById(String id) async {
    final row = await _db.getProjectById(id);
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<void> create(Project project) {
    return _db.insertProject(_toCompanion(project));
  }

  @override
  Future<void> update(Project project) {
    return _db.updateProject(_toCompanion(project));
  }

  @override
  Future<void> delete(String id) {
    return _db.deleteProject(id);
  }

  @override
  Future<Project> duplicate(Project project) async {
    final now = DateTime.now();
    final copy = Project(
      id: now.microsecondsSinceEpoch.toString(),
      name: 'Copy of ${project.name}',
      location: project.location,
      client: project.client,
      structureType: project.structureType,
      units: project.units,
      createdAt: now,
      updatedAt: now,
      activeLevelId: project.activeLevelId,
    );
    await create(copy);
    return copy;
  }

  Project _mapRow(ProjectRow row) {
    return Project(
      id: row.id,
      name: row.name,
      location: row.location,
      client: row.client,
      structureType: row.structureType,
      units: row.units,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      activeLevelId: row.activeLevelId,
    );
  }

  ProjectsCompanion _toCompanion(Project project) {
    return ProjectsCompanion(
      id: Value(project.id),
      name: Value(project.name),
      location: Value(project.location),
      client: Value(project.client),
      structureType: Value(project.structureType),
      units: Value(project.units),
      createdAt: Value(project.createdAt),
      updatedAt: Value(project.updatedAt),
      activeLevelId: Value(project.activeLevelId),
    );
  }
}
