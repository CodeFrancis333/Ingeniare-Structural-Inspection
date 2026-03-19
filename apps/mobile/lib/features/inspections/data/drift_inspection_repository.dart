import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/inspection.dart';
import 'inspection_repository.dart';

class DriftInspectionRepository implements InspectionRepository {
  DriftInspectionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Inspection>> watchInspections(String projectId, String elementId) {
    return _db.watchInspections(projectId, elementId).map((rows) {
      return rows
          .map((r) => Inspection(
                id: r.id,
                elementId: r.elementId,
                condition: r.condition,
                severity: r.severity,
                notes: r.notes,
                photoPath: r.photoPath,
              ))
          .toList(growable: false);
    });
  }

  @override
  Future<void> upsert(Inspection inspection, String projectId) {
    return _db.insertInspection(
      InspectionsCompanion(
        id: Value(inspection.id),
        projectId: Value(projectId),
        elementId: Value(inspection.elementId),
        condition: Value(inspection.condition),
        severity: Value(inspection.severity),
        notes: Value(inspection.notes),
        photoPath: Value(inspection.photoPath),
      ),
    );
  }

  @override
  Future<void> delete(String id, String projectId) {
    return _db.deleteInspection(id, projectId);
  }
}
