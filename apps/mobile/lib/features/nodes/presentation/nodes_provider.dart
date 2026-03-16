import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/node.dart';

class NodeQuery {
  final String projectId;
  final String levelId;

  const NodeQuery({required this.projectId, required this.levelId});
}

final nodesProvider = StreamProvider.family<List<Node>, NodeQuery>((ref, query) {
  return ref.watch(nodeRepositoryProvider).watchNodes(query.projectId, query.levelId);
});
