import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/material.dart';
import 'material_repository.dart';

class DriftMaterialRepository implements MaterialRepository {
  DriftMaterialRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Material>> watchMaterials(String projectId) {
    return _db.watchMaterials(projectId).map((rows) {
      return rows
          .map((r) => Material(id: r.id, name: r.name, type: r.type, grade: r.grade))
          .toList(growable: false);
    });
  }

  @override
  Future<void> create(Material material, String projectId) {
    return _db.insertMaterial(
      MaterialsCompanion(
        id: Value(material.id),
        projectId: Value(projectId),
        name: Value(material.name),
        type: Value(material.type),
        grade: Value(material.grade),
      ),
    );
  }
}
