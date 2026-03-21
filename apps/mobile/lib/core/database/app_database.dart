import 'package:drift/drift.dart';

import 'connection/connection_stub.dart'
    if (dart.library.html) 'connection/connection_web.dart'
    if (dart.library.io) 'connection/connection_io.dart';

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
  TextColumn get activeLevelId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('LevelRow')
class Levels extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get name => text()();
  RealColumn get elevation => real()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('GridLineRow')
class GridLines extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get levelId => text().nullable()();
  TextColumn get axisType => text()();
  TextColumn get label => text()();
  RealColumn get position => real()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NodeRow')
class Nodes extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get levelId => text()();
  RealColumn get x => real()();
  RealColumn get y => real()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ElementRow')
class Elements extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get levelId => text()();
  TextColumn get type => text()();
  TextColumn get startNodeId => text()();
  TextColumn get endNodeId => text()();
  TextColumn get tag => text().nullable()();
  TextColumn get remarks => text().nullable()();
  TextColumn get section => text().nullable()();
  TextColumn get material => text().nullable()();
  RealColumn get width => real().nullable()();
  RealColumn get height => real().nullable()();
  RealColumn get thickness => real().nullable()();
  RealColumn get betaAngle => real().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MaterialRow')
class Materials extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get grade => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SectionRow')
class Sections extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get materialId => text()();
  RealColumn get width => real().nullable()();
  RealColumn get depth => real().nullable()();
  TextColumn get sectionSource => text().withDefault(const Constant('user_defined'))();
  TextColumn get shapeType => text().withDefault(const Constant('rectangular'))();
  TextColumn get metadataJson => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('InspectionRow')
class Inspections extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get elementId => text()();
  TextColumn get condition => text()();
  TextColumn get severity => text()();
  TextColumn get notes => text()();
  TextColumn get photoPath => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Projects, Levels, GridLines, Nodes, Elements, Materials, Sections, Inspections])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(levels);
            await m.createTable(gridLines);
          }
          if (from < 3) {
            await m.createTable(nodes);
            await m.createTable(elements);
            await m.addColumn(gridLines, gridLines.levelId);
          }
          if (from < 4) {
            await m.addColumn(projects, projects.activeLevelId);
            await m.addColumn(elements, elements.tag);
            await m.addColumn(elements, elements.remarks);
          }
          if (from < 5) {
            await m.addColumn(elements, elements.section);
            await m.addColumn(elements, elements.material);
          }
          if (from < 6) {
            await m.createTable(materials);
            await m.createTable(sections);
            await m.createTable(inspections);
          }
          if (from < 7) {
            await m.addColumn(elements, elements.width);
            await m.addColumn(elements, elements.height);
            await m.addColumn(elements, elements.thickness);
          }
          if (from < 8) {
            await m.addColumn(elements, elements.betaAngle);
          }
          if (from < 9) {
            await m.addColumn(sections, sections.sectionSource);
            await m.addColumn(sections, sections.shapeType);
            await m.addColumn(sections, sections.metadataJson);
          }
        },
      );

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

  Stream<List<LevelRow>> watchLevels(String projectId) {
    return (select(levels)..where((tbl) => tbl.projectId.equals(projectId))..orderBy([
          (tbl) => OrderingTerm(expression: tbl.sortOrder),
        ])).watch();
  }

  Future<void> insertLevel(LevelsCompanion entry) {
    return into(levels).insert(entry);
  }

  Stream<List<GridLineRow>> watchGridLines(String projectId, String? levelId) {
    final query = select(gridLines)..where((tbl) => tbl.projectId.equals(projectId));
    if (levelId != null) {
      query.where((tbl) => tbl.levelId.equals(levelId) | tbl.levelId.isNull());
    }
    query.orderBy([
      (tbl) => OrderingTerm(expression: tbl.axisType),
      (tbl) => OrderingTerm(expression: tbl.position),
    ]);
    return query.watch();
  }

  Future<void> insertGridLine(GridLinesCompanion entry) {
    return into(gridLines).insert(entry);
  }

  Future<void> updateGridLine(GridLinesCompanion entry) {
    return update(gridLines).replace(entry);
  }

  Future<void> deleteGridLine(String id, String projectId) {
    return (delete(gridLines)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Stream<List<NodeRow>> watchNodes(String projectId, String levelId) {
    return (select(nodes)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.levelId.equals(levelId)))
        .watch();
  }

  Future<void> insertNode(NodesCompanion entry) {
    return into(nodes).insert(entry);
  }

  Future<void> updateNode(NodesCompanion entry) {
    return update(nodes).replace(entry);
  }

  Future<void> deleteNode(String id, String projectId) {
    return (delete(nodes)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<void> deleteElementsByNode(String nodeId, String projectId) {
    return (delete(elements)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.startNodeId.equals(nodeId) | tbl.endNodeId.equals(nodeId)))
        .go();
  }

  Stream<List<ElementRow>> watchElements(String projectId, String levelId) {
    return (select(elements)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.levelId.equals(levelId)))
        .watch();
  }

  Future<void> insertElement(ElementsCompanion entry) {
    return into(elements).insert(entry);
  }

  Future<void> updateElement(ElementsCompanion entry) {
    return update(elements).replace(entry);
  }

  Future<void> deleteElement(String id, String projectId) {
    return (delete(elements)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Stream<List<MaterialRow>> watchMaterials(String projectId) {
    return (select(materials)..where((tbl) => tbl.projectId.equals(projectId))).watch();
  }

  Future<void> insertMaterial(MaterialsCompanion entry) {
    return into(materials).insert(entry);
  }

  Stream<List<SectionRow>> watchSections(String projectId) {
    return (select(sections)..where((tbl) => tbl.projectId.equals(projectId))).watch();
  }

  Future<void> insertSection(SectionsCompanion entry) {
    return into(sections).insert(entry);
  }

  Stream<List<InspectionRow>> watchInspections(String projectId, String elementId) {
    return (select(inspections)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.elementId.equals(elementId)))
        .watch();
  }

  Future<void> insertInspection(InspectionsCompanion entry) {
    return into(inspections).insertOnConflictUpdate(entry);
  }

  Future<void> deleteInspection(String id, String projectId) {
    return (delete(inspections)
          ..where((tbl) => tbl.projectId.equals(projectId))
          ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<void> clearProjectData(String projectId) {
    return transaction(() async {
      await (delete(inspections)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(elements)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(nodes)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(gridLines)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(levels)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(sections)..where((tbl) => tbl.projectId.equals(projectId))).go();
      await (delete(materials)..where((tbl) => tbl.projectId.equals(projectId))).go();
    });
  }
}
