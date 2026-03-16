import 'dart:async';

import '../domain/node.dart';
import 'node_repository.dart';

class InMemoryNodeRepository implements NodeRepository {
  final List<_NodeRow> _rows = <_NodeRow>[];
  final StreamController<List<Node>> _controller = StreamController.broadcast();

  @override
  Stream<List<Node>> watchNodes(String projectId, String levelId) async* {
    yield _rows
        .where((r) => r.projectId == projectId && r.node.levelId == levelId)
        .map((r) => r.node)
        .toList(growable: false);
    yield* _controller.stream.map((nodes) {
      return nodes.where((n) => n.levelId == levelId).toList(growable: false);
    });
  }

  @override
  Future<void> create(Node node, String projectId) async {
    _rows.add(_NodeRow(projectId: projectId, node: node));
    _controller.add(_rows.map((r) => r.node).toList(growable: false));
  }

  @override
  Future<void> update(Node node, String projectId) async {
    final index = _rows.indexWhere((r) => r.projectId == projectId && r.node.id == node.id);
    if (index == -1) return;
    _rows[index] = _NodeRow(projectId: projectId, node: node);
    _controller.add(_rows.map((r) => r.node).toList(growable: false));
  }

  @override
  Future<void> delete(String id, String projectId) async {
    _rows.removeWhere((r) => r.projectId == projectId && r.node.id == id);
    _controller.add(_rows.map((r) => r.node).toList(growable: false));
  }
}

class _NodeRow {
  _NodeRow({required this.projectId, required this.node});

  final String projectId;
  final Node node;
}
