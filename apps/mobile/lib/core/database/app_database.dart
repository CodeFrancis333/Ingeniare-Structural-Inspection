import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift/web.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DataClassName('ProjectRow')
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get location => text().nullable()();
  TextColumn get client => text().nullable()();
  TextColumn get structureType => text().nullable()();
  TextColumn get units => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Projects])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  Stream<List<ProjectRow>> watchProjects() {
    return select(projects).watch();
  }

  Future<ProjectRow?> getProjectById(String id) {
    return (select(projects)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<void> insertProject(ProjectsCompanion entry) {
    return into(projects).insert(entry);
  }

  Future<void> updateProject(ProjectsCompanion entry) {
    return update(projects).replace(entry);
  }

  Future<void> deleteProject(String id) {
    return (delete(projects)..where((tbl) => tbl.id.equals(id))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    if (kIsWeb) {
      return WebDatabase('inspection_app_db');
    }

    final Directory dir = await getApplicationDocumentsDirectory();
    final File file = File(p.join(dir.path, 'inspection_app.sqlite'));
    return NativeDatabase(file);
  });
}
