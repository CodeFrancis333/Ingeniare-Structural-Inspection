import '../domain/inspection.dart';

abstract class InspectionRepository {
  Stream<List<Inspection>> watchInspections(String projectId, String elementId);
  Future<void> upsert(Inspection inspection, String projectId);
  Future<void> delete(String id, String projectId);
}
