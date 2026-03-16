import 'dart:convert';

import '../elements/domain/element.dart';
import '../nodes/domain/node.dart';

String exportNodesAndElements({required List<Node> nodes, required List<Element> elements}) {
  final map = {
    'nodes': nodes.map((n) => n.toJson()).toList(growable: false),
    'elements': elements.map((e) => e.toJson()).toList(growable: false),
  };
  return const JsonEncoder.withIndent('  ').convert(map);
}
