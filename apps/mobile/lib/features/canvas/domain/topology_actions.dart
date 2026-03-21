import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Offset;

import '../../../core/undo/undo_command.dart';
import '../../elements/data/element_repository.dart';
import '../../elements/domain/element.dart' as model;
import '../../grids/data/grid_repository.dart';
import '../../grids/domain/grid_line.dart';
import '../../levels/domain/level.dart';
import '../../nodes/data/node_repository.dart';
import '../../nodes/domain/node.dart';
import 'commands.dart';

const double _canvasCenter = 1000;
const double _unitScale = 50;
const double _positionTolerance = 0.0001;
const double _pointTolerance = 1.5;

List<UndoCommand> buildAutoGridCommandsForNodes({
  required List<Node> nodes,
  required Level? level,
  required List<GridLine> existingLines,
  required GridRepository gridRepo,
  required String projectId,
}) {
  if (nodes.isEmpty || level == null || level.elevation != 0) {
    return const <UndoCommand>[];
  }

  final commands = <UndoCommand>[];
  final simulatedLines = [...existingLines];
  for (final node in nodes) {
    final verticalPosition = (node.x - _canvasCenter) / _unitScale;
    final horizontalPosition = (_canvasCenter - node.y) / _unitScale;

    if (!_hasGridAtPosition(simulatedLines, GridAxisType.vertical, verticalPosition)) {
      final line = GridLine(
        id: '${DateTime.now().microsecondsSinceEpoch}${commands.length}v',
        axisType: GridAxisType.vertical,
        label: _nextVerticalLabel(simulatedLines),
        position: verticalPosition,
        levelId: null,
      );
      simulatedLines.add(line);
      commands.add(AddGridLineCommand(gridRepo, projectId, line));
    }

    if (!_hasGridAtPosition(simulatedLines, GridAxisType.horizontal, horizontalPosition)) {
      final line = GridLine(
        id: '${DateTime.now().microsecondsSinceEpoch}${commands.length}h',
        axisType: GridAxisType.horizontal,
        label: _nextHorizontalLabel(simulatedLines),
        position: horizontalPosition,
        levelId: null,
      );
      simulatedLines.add(line);
      commands.add(AddGridLineCommand(gridRepo, projectId, line));
    }
  }

  return commands;
}

List<UndoCommand> buildSplitCommandsForMovedNodes({
  required List<Node> movedNodes,
  required List<model.Element> elements,
  required List<Node> nodes,
  required ElementRepository elementRepo,
  required String projectId,
}) {
  if (movedNodes.isEmpty) {
    return const <UndoCommand>[];
  }

  final nodeMap = {
    for (final node in nodes) node.id: node,
    for (final node in movedNodes) node.id: node,
  };
  final commands = <UndoCommand>[];
  final alreadySplit = <String>{};

  for (final movedNode in movedNodes) {
    final point = Offset(movedNode.x, movedNode.y);
    for (final element in elements) {
      if (alreadySplit.contains(element.id)) continue;
      if (!_isSplittableType(element.type)) continue;
      if (element.startNodeId == movedNode.id || element.endNodeId == movedNode.id) continue;

      final start = nodeMap[element.startNodeId];
      final end = nodeMap[element.endNodeId];
      if (start == null || end == null) continue;

      final startPoint = Offset(start.x, start.y);
      final endPoint = Offset(end.x, end.y);
      if (!_liesOnSegment(point, startPoint, endPoint)) continue;
      if ((point - startPoint).distance <= _pointTolerance || (point - endPoint).distance <= _pointTolerance) {
        continue;
      }

      final first = _cloneElement(
        element,
        idSuffix: 'a',
        startNodeId: element.startNodeId,
        endNodeId: movedNode.id,
      );
      final second = _cloneElement(
        element,
        idSuffix: 'b',
        startNodeId: movedNode.id,
        endNodeId: element.endNodeId,
      );
      commands.add(DeleteElementCommand(elementRepo, projectId, element));
      commands.add(AddElementCommand(elementRepo, projectId, first));
      commands.add(AddElementCommand(elementRepo, projectId, second));
      alreadySplit.add(element.id);
    }
  }

  return commands;
}

List<UndoCommand> buildDeleteNodeCommands({
  required List<Node> nodesToDelete,
  required List<model.Element> elements,
  required NodeRepository nodeRepo,
  required ElementRepository elementRepo,
  required String projectId,
  required List<Node> nodes,
}) {
  final commands = <UndoCommand>[];
  final deletedElements = <String>{};

  for (final node in nodesToDelete) {
    final connected = elements
        .where(
          (element) =>
              !deletedElements.contains(element.id) &&
              (element.startNodeId == node.id || element.endNodeId == node.id),
        )
        .toList();

    final merged = _buildMergedElementForDeletedNode(node, connected, nodes);
    if (merged != null) {
      for (final element in connected) {
        deletedElements.add(element.id);
        commands.add(DeleteElementCommand(elementRepo, projectId, element));
      }
      commands.add(DeleteNodeCommand(nodeRepo, elementRepo, projectId, node, const <model.Element>[]));
      commands.add(AddElementCommand(elementRepo, projectId, merged));
      continue;
    }

    final remaining = connected.where((element) => !deletedElements.contains(element.id)).toList();
    for (final element in remaining) {
      deletedElements.add(element.id);
    }
    commands.add(DeleteNodeCommand(nodeRepo, elementRepo, projectId, node, remaining));
  }

  return commands;
}

model.Element? _buildMergedElementForDeletedNode(
  Node node,
  List<model.Element> connected,
  List<Node> nodes,
) {
  if (connected.length != 2) return null;
  final first = connected[0];
  final second = connected[1];
  if (!_isSplittableType(first.type) || first.type != second.type) return null;
  if (!_sameGeometry(first, second)) return null;

  final firstOther = first.startNodeId == node.id ? first.endNodeId : first.startNodeId;
  final secondOther = second.startNodeId == node.id ? second.endNodeId : second.startNodeId;
  if (firstOther == secondOther) return null;

  final nodeMap = {for (final value in nodes) value.id: value};
  final a = nodeMap[firstOther];
  final b = nodeMap[secondOther];
  if (a == null || b == null) return null;

  final pa = Offset(a.x, a.y);
  final pb = Offset(node.x, node.y);
  final pc = Offset(b.x, b.y);
  final cross = ((pb.dx - pa.dx) * (pc.dy - pa.dy)) - ((pb.dy - pa.dy) * (pc.dx - pa.dx));
  if (cross.abs() > _pointTolerance) return null;

  return model.Element(
    id: '${DateTime.now().microsecondsSinceEpoch}m',
    levelId: first.levelId,
    type: first.type,
    startNodeId: firstOther,
    endNodeId: secondOther,
    tag: first.tag ?? second.tag,
    remarks: first.remarks ?? second.remarks,
    section: first.section,
    material: first.material,
    width: first.width,
    height: first.height,
    thickness: first.thickness,
    betaAngle: first.betaAngle,
  );
}

bool _sameGeometry(model.Element a, model.Element b) {
  return a.section == b.section &&
      a.material == b.material &&
      a.width == b.width &&
      a.height == b.height &&
      a.thickness == b.thickness &&
      a.betaAngle == b.betaAngle &&
      a.remarks == b.remarks;
}

bool _isSplittableType(model.ElementType type) {
  return type == model.ElementType.beam ||
      type == model.ElementType.wall ||
      type == model.ElementType.brace;
}

bool _liesOnSegment(Offset point, Offset a, Offset b) {
  final ab = b - a;
  final ap = point - a;
  final area = (ab.dx * ap.dy - ab.dy * ap.dx).abs();
  if (area > _pointTolerance * math.max(1, ab.distance)) {
    return false;
  }
  final dot = ap.dx * ab.dx + ap.dy * ab.dy;
  if (dot < 0) return false;
  final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
  if (dot > lengthSquared) return false;
  return true;
}

bool _hasGridAtPosition(List<GridLine> lines, GridAxisType axisType, double position) {
  return lines.any((line) => line.axisType == axisType && (line.position - position).abs() <= _positionTolerance);
}

String _nextHorizontalLabel(List<GridLine> lines) {
  final numericLabels = lines
      .where((line) => line.axisType == GridAxisType.horizontal)
      .map((line) => int.tryParse(line.label))
      .whereType<int>()
      .toList();
  final next = numericLabels.isEmpty ? 1 : numericLabels.reduce(math.max) + 1;
  return next.toString();
}

String _nextVerticalLabel(List<GridLine> lines) {
  final labels = lines.where((line) => line.axisType == GridAxisType.vertical).map((line) => line.label).toList();
  if (labels.isEmpty) return 'A';
  var index = 0;
  while (labels.contains(_alphaLabel(index))) {
    index++;
  }
  return _alphaLabel(index);
}

String _alphaLabel(int index) {
  var value = index;
  var label = '';
  do {
    label = String.fromCharCode(65 + (value % 26)) + label;
    value = (value ~/ 26) - 1;
  } while (value >= 0);
  return label;
}

model.Element _cloneElement(
  model.Element source, {
  required String idSuffix,
  required String startNodeId,
  required String endNodeId,
}) {
  return model.Element(
    id: '${DateTime.now().microsecondsSinceEpoch}$idSuffix',
    levelId: source.levelId,
    type: source.type,
    startNodeId: startNodeId,
    endNodeId: endNodeId,
    tag: source.tag,
    remarks: source.remarks,
    section: source.section,
    material: source.material,
    width: source.width,
    height: source.height,
    thickness: source.thickness,
    betaAngle: source.betaAngle,
  );
}
