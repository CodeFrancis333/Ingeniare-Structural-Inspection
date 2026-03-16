import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../features/elements/data/drift_element_repository.dart';
import '../features/elements/data/element_repository.dart';
import '../features/elements/data/in_memory_element_repository.dart';
import '../features/grids/data/drift_grid_repository.dart';
import '../features/grids/data/grid_repository.dart';
import '../features/grids/data/in_memory_grid_repository.dart';
import '../features/grids/domain/grid_line.dart';
import '../features/inspections/data/drift_inspection_repository.dart';
import '../features/inspections/data/in_memory_inspection_repository.dart';
import '../features/inspections/data/inspection_repository.dart';
import '../features/levels/data/drift_level_repository.dart';
import '../features/levels/data/in_memory_level_repository.dart';
import '../features/levels/data/level_repository.dart';
import '../features/levels/domain/level.dart';
import '../features/materials/data/drift_material_repository.dart';
import '../features/materials/data/in_memory_material_repository.dart';
import '../features/materials/data/material_repository.dart';
import '../features/nodes/data/drift_node_repository.dart';
import '../features/nodes/data/in_memory_node_repository.dart';
import '../features/nodes/data/node_repository.dart';
import '../features/projects/data/drift_project_repository.dart';
import '../features/projects/data/in_memory_project_repository.dart';
import '../features/projects/data/project_repository.dart';
import '../features/projects/domain/project.dart';
import '../features/sections/data/drift_section_repository.dart';
import '../features/sections/data/in_memory_section_repository.dart';
import '../features/sections/data/section_repository.dart';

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

final levelRepositoryProvider = Provider<LevelRepository>((ref) {
  if (kIsWeb) {
    return InMemoryLevelRepository(seed: _seedLevels());
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftLevelRepository(db);
});

final gridRepositoryProvider = Provider<GridRepository>((ref) {
  if (kIsWeb) {
    return InMemoryGridRepository(seed: _seedGridLines());
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftGridRepository(db);
});

final nodeRepositoryProvider = Provider<NodeRepository>((ref) {
  if (kIsWeb) {
    return InMemoryNodeRepository();
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftNodeRepository(db);
});

final elementRepositoryProvider = Provider<ElementRepository>((ref) {
  if (kIsWeb) {
    return InMemoryElementRepository();
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftElementRepository(db);
});

final materialRepositoryProvider = Provider<MaterialRepository>((ref) {
  if (kIsWeb) {
    return InMemoryMaterialRepository();
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftMaterialRepository(db);
});

final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  if (kIsWeb) {
    return InMemorySectionRepository();
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftSectionRepository(db);
});

final inspectionRepositoryProvider = Provider<InspectionRepository>((ref) {
  if (kIsWeb) {
    return InMemoryInspectionRepository();
  }
  final db = ref.watch(appDatabaseProvider);
  return DriftInspectionRepository(db);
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
      activeLevelId: null,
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
      activeLevelId: null,
    ),
  ];
}

List<Level> _seedLevels() {
  return <Level>[
    const Level(id: 'lvl-0', name: 'Ground', elevation: 0.0, sortOrder: 0),
  ];
}

List<GridLine> _seedGridLines() {
  return <GridLine>[
    const GridLine(id: 'g1', axisType: GridAxisType.horizontal, label: '1', position: 0.0, levelId: null),
    const GridLine(id: 'g2', axisType: GridAxisType.vertical, label: 'A', position: 0.0, levelId: null),
  ];
}
