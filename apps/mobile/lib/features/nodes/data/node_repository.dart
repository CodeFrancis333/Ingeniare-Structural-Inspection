import '../domain/node.dart';

abstract class NodeRepository {
  Stream<List<Node>> watchNodes(String projectId, String levelId);
  Future<void> create(Node node, String projectId);
  Future<void> update(Node node, String projectId);
  Future<void> delete(String id, String projectId);
}
