import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/node.dart';
import 'node_repository.dart';

class DriftNodeRepository implements NodeRepository {
  DriftNodeRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Node>> watchNodes(String projectId, String levelId) {
    return _db.watchNodes(projectId, levelId).map((rows) {
      return rows.map(_mapRow).toList(growable: false);
    });
  }

  @override
  Future<void> create(Node node, String projectId) {
    return _db.insertNode(_toCompanion(node, projectId));
  }

  @override
  Future<void> update(Node node, String projectId) {
    return _db.updateNode(_toCompanion(node, projectId));
  }

  @override
  Future<void> delete(String id, String projectId) async {
    await _db.deleteElementsByNode(id, projectId);
    await _db.deleteNode(id, projectId);
  }

  Node _mapRow(NodeRow row) {
    return Node(
      id: row.id,
      levelId: row.levelId,
      x: row.x,
      y: row.y,
    );
  }

  NodesCompanion _toCompanion(Node node, String projectId) {
    return NodesCompanion(
      id: Value(node.id),
      projectId: Value(projectId),
      levelId: Value(node.levelId),
      x: Value(node.x),
      y: Value(node.y),
    );
  }
}
