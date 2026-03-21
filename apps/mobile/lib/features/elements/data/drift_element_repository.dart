import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/element.dart';
import 'element_repository.dart';

class DriftElementRepository implements ElementRepository {
  DriftElementRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Element>> watchElements(String projectId, String levelId) {
    return _db.watchElements(projectId, levelId).map((rows) {
      return rows.map(_mapRow).toList(growable: false);
    });
  }

  @override
  Future<void> create(Element element, String projectId) {
    return _db.insertElement(_toCompanion(element, projectId));
  }

  @override
  Future<void> update(Element element, String projectId) {
    return _db.updateElement(_toCompanion(element, projectId));
  }

  @override
  Future<void> delete(String id, String projectId) {
    return _db.deleteElement(id, projectId);
  }

  Element _mapRow(ElementRow row) {
    return Element(
      id: row.id,
      levelId: row.levelId,
      type: ElementType.values.firstWhere(
        (t) => t.name == row.type,
        orElse: () => ElementType.beam,
      ),
      startNodeId: row.startNodeId,
      endNodeId: row.endNodeId,
      tag: row.tag,
      remarks: row.remarks,
      section: row.section,
      material: row.material,
      width: row.width,
      height: row.height,
      thickness: row.thickness,
      betaAngle: row.betaAngle,
    );
  }

  ElementsCompanion _toCompanion(Element element, String projectId) {
    return ElementsCompanion(
      id: Value(element.id),
      projectId: Value(projectId),
      levelId: Value(element.levelId),
      type: Value(element.type.name),
      startNodeId: Value(element.startNodeId),
      endNodeId: Value(element.endNodeId),
      tag: Value(element.tag),
      remarks: Value(element.remarks),
      section: Value(element.section),
      material: Value(element.material),
      width: Value(element.width),
      height: Value(element.height),
      thickness: Value(element.thickness),
      betaAngle: Value(element.betaAngle),
    );
  }
}
