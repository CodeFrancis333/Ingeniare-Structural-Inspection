import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/section.dart';
import 'section_repository.dart';

class DriftSectionRepository implements SectionRepository {
  DriftSectionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Section>> watchSections(String projectId) {
    return _db.watchSections(projectId).map((rows) {
      return rows
          .map((r) => Section(
                id: r.id,
                name: r.name,
                category: r.category,
                materialId: r.materialId,
                width: r.width,
                depth: r.depth,
              ))
          .toList(growable: false);
    });
  }

  @override
  Future<void> create(Section section, String projectId) {
    return _db.insertSection(
      SectionsCompanion(
        id: Value(section.id),
        projectId: Value(projectId),
        name: Value(section.name),
        category: Value(section.category),
        materialId: Value(section.materialId),
        width: Value(section.width),
        depth: Value(section.depth),
      ),
    );
  }
}
