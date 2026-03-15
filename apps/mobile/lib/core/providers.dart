import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../features/projects/data/drift_project_repository.dart';
import '../features/projects/data/in_memory_project_repository.dart';
import '../features/projects/data/project_repository.dart';
import '../features/projects/domain/project.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  if (kIsWeb) {
    return InMemoryProjectRepository(seed: _seedProjects());
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftProjectRepository(db);
});

final projectsProvider = StreamProvider<List<Project>>((ref) {
  return ref.watch(projectRepositoryProvider).watchProjects();
});

List<Project> _seedProjects() {
  return <Project>[
    Project(
      id: 'p1',
      name: 'Municipal Hall Inspection',
      location: 'San Isidro',
      client: 'LGU',
      structureType: 'RC Building',
      units: 'Metric',
      createdAt: DateTime(2026, 3, 10, 9, 0),
      updatedAt: DateTime(2026, 3, 15, 11, 15),
    ),
    Project(
      id: 'p2',
      name: 'School Retrofit Survey',
      location: 'Tarlac',
      client: 'DepEd',
      structureType: 'RC School',
      units: 'Metric',
      createdAt: DateTime(2026, 3, 12, 8, 30),
      updatedAt: DateTime(2026, 3, 14, 16, 45),
    ),
  ];
}
