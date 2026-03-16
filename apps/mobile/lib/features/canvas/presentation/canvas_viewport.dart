import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../grids/domain/grid_line.dart';
import '../../grids/presentation/grids_provider.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../../core/providers.dart';
import '../domain/commands.dart';
import '../domain/tool_mode.dart';
import 'history_provider.dart';
import 'selection_provider.dart';
import 'snap_provider.dart';
import 'tool_mode_provider.dart';

class CanvasViewport extends ConsumerStatefulWidget {
  final String projectId;

  const CanvasViewport({super.key, required this.projectId});

  @override
  ConsumerState<CanvasViewport> createState() => _CanvasViewportState();
}

class _CanvasViewportState extends ConsumerState<CanvasViewport> {
  late final TransformationController _controller;
  String? _pendingBeamStartId;
  String? _draggingNodeId;
  Node? _dragStartNode;

  @override
  void initState() {
    super.initState();
    _controller = TransformationController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap(
    TapDownDetails details,
    List<GridLine> lines,
    List<Node> nodes,
    List<model.Element> elements,
    String levelId,
  ) async {
    final tool = ref.read(toolModeProvider);
    final history = ref.read(historyProvider);
    final RenderBox box = context.findRenderObject() as RenderBox;
    final local = box.globalToLocal(details.globalPosition);
    final inverse = Matrix4.inverted(_controller.value);
    final scenePoint = MatrixUtils.transformPoint(inverse, local);
    final snapEnabled = ref.read(snapEnabledProvider);

    if (tool == ToolMode.node) {
      final target = snapEnabled ? _snapToGrid(scenePoint, lines, threshold: 14) : scenePoint;
      final node = Node(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        levelId: levelId,
        x: target.dx,
        y: target.dy,
      );
      await history.execute(AddNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, node));
      return;
    }

    if (tool == ToolMode.beam) {
      final nearest = _nearestNode(scenePoint, nodes, threshold: 18);
      if (nearest == null) return;

      if (_pendingBeamStartId == null) {
        setState(() => _pendingBeamStartId = nearest.id);
      } else if (_pendingBeamStartId != nearest.id) {
        final nextTag = 'B${elements.length + 1}';
        final element = model.Element(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          levelId: levelId,
          type: model.ElementType.beam,
          startNodeId: _pendingBeamStartId!,
          endNodeId: nearest.id,
          tag: nextTag,
          remarks: null,
          section: null,
          material: null,
        );
        await history.execute(AddBeamCommand(ref.read(elementRepositoryProvider), widget.projectId, element));
        setState(() => _pendingBeamStartId = null);
      }
      return;
    }

    if (tool == ToolMode.select) {
      final hitNode = _nearestNode(scenePoint, nodes, threshold: 16);
      if (hitNode != null) {
        ref.read(selectionProvider.notifier).selectNode(hitNode.id);
        return;
      }
      final hitElement = _nearestElement(scenePoint, elements, nodes, threshold: 10);
      if (hitElement != null) {
        ref.read(selectionProvider.notifier).selectElement(hitElement.id);
        return;
      }
      ref.read(selectionProvider.notifier).clear();
    }
  }

  void _handlePanStart(
    DragStartDetails details,
    List<Node> nodes,
    String levelId,
  ) {
    final tool = ref.read(toolModeProvider);
    if (tool != ToolMode.select) return;

    final RenderBox box = context.findRenderObject() as RenderBox;
    final local = box.globalToLocal(details.globalPosition);
    final inverse = Matrix4.inverted(_controller.value);
    final scenePoint = MatrixUtils.transformPoint(inverse, local);

    final hitNode = _nearestNode(scenePoint, nodes, threshold: 16);
    if (hitNode != null) {
      _draggingNodeId = hitNode.id;
      _dragStartNode = hitNode;
      ref.read(selectionProvider.notifier).selectNode(hitNode.id);
    }
  }

  void _handlePanUpdate(
    DragUpdateDetails details,
    List<GridLine> lines,
    List<Node> nodes,
    String levelId,
  ) {
    if (_draggingNodeId == null) return;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final local = box.globalToLocal(details.globalPosition);
    final inverse = Matrix4.inverted(_controller.value);
    final scenePoint = MatrixUtils.transformPoint(inverse, local);
    final snapEnabled = ref.read(snapEnabledProvider);
    final target = snapEnabled ? _snapToGrid(scenePoint, lines, threshold: 14) : scenePoint;

    final node = nodes.firstWhere(
      (n) => n.id == _draggingNodeId,
      orElse: () => const Node(id: '', levelId: '', x: 0, y: 0),
    );
    if (node.id.isEmpty) return;

    final updated = Node(id: node.id, levelId: node.levelId, x: target.dx, y: target.dy);
    ref.read(nodeRepositoryProvider).update(updated, widget.projectId);
  }

  void _handlePanEnd(DragEndDetails details, List<Node> nodes) {
    if (_draggingNodeId == null || _dragStartNode == null) {
      _draggingNodeId = null;
      _dragStartNode = null;
      return;
    }

    final current = nodes.firstWhere(
      (n) => n.id == _draggingNodeId,
      orElse: () => _dragStartNode!,
    );

    if (current.x != _dragStartNode!.x || current.y != _dragStartNode!.y) {
      ref.read(historyProvider).record(
            MoveNodeCommand(
              ref.read(nodeRepositoryProvider),
              widget.projectId,
              _dragStartNode!,
              current,
            ),
          );
    }

    _draggingNodeId = null;
    _dragStartNode = null;
  }

  model.Element? _nearestElement(
    Offset point,
    List<model.Element> elements,
    List<Node> nodes, {
    required double threshold,
  }) {
    final nodeMap = {for (final n in nodes) n.id: Offset(n.x, n.y)};
    model.Element? best;
    double bestDist = double.infinity;

    for (final element in elements) {
      if (element.type != model.ElementType.beam) continue;
      final a = nodeMap[element.startNodeId];
      final b = nodeMap[element.endNodeId];
      if (a == null || b == null) continue;
      final dist = _distancePointToSegment(point, a, b);
      if (dist < bestDist) {
        bestDist = dist;
        best = element;
      }
    }

    if (bestDist <= threshold) return best;
    return null;
  }

  double _distancePointToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final ap = p - a;
    final abLenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (abLenSq == 0) return (p - a).distance;
    final t = (ap.dx * ab.dx + ap.dy * ab.dy) / abLenSq;
    if (t <= 0) return (p - a).distance;
    if (t >= 1) return (p - b).distance;
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }

  Node? _nearestNode(Offset point, List<Node> nodes, {required double threshold}) {
    Node? best;
    double bestDist = double.infinity;
    for (final node in nodes) {
      final dist = (Offset(node.x, node.y) - point).distance;
      if (dist < bestDist) {
        bestDist = dist;
        best = node;
      }
    }
    if (bestDist <= threshold) return best;
    return null;
  }

  Offset _snapToGrid(Offset point, List<GridLine> lines, {required double threshold}) {
    final center = const Offset(1000, 1000); // matches canvas size/2

    final verticals = <double>[];
    final horizontals = <double>[];

    for (final line in lines) {
      final offset = line.position * GridPainter.unitScale;
      if (line.axisType == GridAxisType.vertical) {
        verticals.add(center.dx + offset);
      } else {
        horizontals.add(center.dy - offset);
      }
    }

    double snapX = point.dx;
    double snapY = point.dy;

    if (verticals.isNotEmpty) {
      double best = verticals.first;
      double bestDist = (point.dx - best).abs();
      for (final x in verticals) {
        final dist = (point.dx - x).abs();
        if (dist < bestDist) {
          bestDist = dist;
          best = x;
        }
      }
      if (bestDist <= threshold) snapX = best;
    }

    if (horizontals.isNotEmpty) {
      double best = horizontals.first;
      double bestDist = (point.dy - best).abs();
      for (final y in horizontals) {
        final dist = (point.dy - y).abs();
        if (dist < bestDist) {
          bestDist = dist;
          best = y;
        }
      }
      if (bestDist <= threshold) snapY = best;
    }

    return Offset(snapX, snapY);
  }

  @override
  Widget build(BuildContext context) {
    final activeLevelId = ref.watch(activeLevelIdProvider(widget.projectId));

    if (activeLevelId == null) {
      return const Center(child: Text('Select an active level to edit'));
    }

    final gridLinesAsync = ref.watch(gridLinesProvider(widget.projectId));
    final nodesAsync = ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final elementsAsync = ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: activeLevelId)));
    final selection = ref.watch(selectionProvider);

    return gridLinesAsync.when(
      data: (lines) {
        return nodesAsync.when(
          data: (nodes) {
            return elementsAsync.when(
              data: (elements) {
                return GestureDetector(
                  onTapDown: (details) => _handleTap(details, lines, nodes, elements, activeLevelId),
                  onPanStart: (details) => _handlePanStart(details, nodes, activeLevelId),
                  onPanUpdate: (details) => _handlePanUpdate(details, lines, nodes, activeLevelId),
                  onPanEnd: (details) => _handlePanEnd(details, nodes),
                  onSecondaryTapDown: (details) async {
                    if (selection.elementId == null) return;
                    final result = await showMenu<String>(
                      context: context,
                      position: RelativeRect.fromLTRB(
                        details.globalPosition.dx,
                        details.globalPosition.dy,
                        details.globalPosition.dx,
                        details.globalPosition.dy,
                      ),
                      items: const [
                        PopupMenuItem(value: 'delete', child: Text('Delete Beam')),
                      ],
                    );
                    if (result == 'delete') {
                      final target = elements.firstWhere(
                        (e) => e.id == selection.elementId,
                        orElse: () => const model.Element(
                          id: '',
                          levelId: '',
                          type: model.ElementType.beam,
                          startNodeId: '',
                          endNodeId: '',
                          tag: null,
                          remarks: null,
                          section: null,
                          material: null,
                        ),
                      );
                      if (target.id.isEmpty) return;
                      await ref.read(historyProvider).execute(
                            DeleteBeamCommand(
                              ref.read(elementRepositoryProvider),
                              widget.projectId,
                              target,
                            ),
                          );
                      ref.read(selectionProvider.notifier).clear();
                    }
                  },
                  onLongPressStart: (details) async {
                    if (selection.elementId == null) return;
                    final target = elements.firstWhere(
                      (e) => e.id == selection.elementId,
                      orElse: () => const model.Element(
                        id: '',
                        levelId: '',
                        type: model.ElementType.beam,
                        startNodeId: '',
                        endNodeId: '',
                        tag: null,
                        remarks: null,
                        section: null,
                        material: null,
                      ),
                    );
                    if (target.id.isEmpty) return;
                    final result = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete beam?'),
                        content: const Text('This will remove the selected beam.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (result == true) {
                      await ref.read(historyProvider).execute(
                            DeleteBeamCommand(
                              ref.read(elementRepositoryProvider),
                              widget.projectId,
                              target,
                            ),
                          );
                      ref.read(selectionProvider.notifier).clear();
                    }
                  },
                  child: InteractiveViewer(
                    transformationController: _controller,
                    minScale: 0.2,
                    maxScale: 5,
                    boundaryMargin: const EdgeInsets.all(1000),
                    child: CustomPaint(
                      size: const Size(2000, 2000),
                      painter: GridPainter(
                        lines: lines,
                        nodes: nodes,
                        elements: elements,
                        pendingBeamStartId: _pendingBeamStartId,
                        selection: selection,
                      ),
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Element error: $err')),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Node error: $err')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Grid error: $err')),
    );
  }
}

class GridPainter extends CustomPainter {
  GridPainter({
    required this.lines,
    required this.nodes,
    required this.elements,
    required this.pendingBeamStartId,
    required this.selection,
  });

  final List<GridLine> lines;
  final List<Node> nodes;
  final List<model.Element> elements;
  final String? pendingBeamStartId;
  final SelectionState selection;
  static const double unitScale = 50; // 1.0 unit = 50 px

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final gridPaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 1.5;

    final axisPaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 2.5;

    // Draw axes
    canvas.drawLine(Offset(0, center.dy), Offset(size.width, center.dy), axisPaint);
    canvas.drawLine(Offset(center.dx, 0), Offset(center.dx, size.height), axisPaint);
    _drawAxisLabel(canvas, Offset(center.dx + 6, center.dy + 6), 'X');
    _drawAxisLabel(canvas, Offset(center.dx + 6, center.dy + 22), 'Y');

    const double labelMargin = 24;

    for (final line in lines) {
      final offset = line.position * unitScale;
      if (line.axisType == GridAxisType.horizontal) {
        final y = center.dy - offset;
        _drawDashedLine(canvas, Offset(0, y), Offset(size.width, y), gridPaint);
        _drawGridLabel(
          canvas,
          Offset(labelMargin, y),
          Offset(labelMargin + 12, y),
          line.label,
        );
      } else {
        final x = center.dx + offset;
        _drawDashedLine(canvas, Offset(x, 0), Offset(x, size.height), gridPaint);
        _drawGridLabel(
          canvas,
          Offset(x, labelMargin),
          Offset(x, labelMargin + 12),
          line.label,
        );
      }
    }

    _drawSpacingDimensions(canvas, size, lines, center);

    final nodeMap = {for (final n in nodes) n.id: Offset(n.x, n.y)};

    final beamPaint = Paint()
      ..color = Colors.blueGrey
      ..strokeWidth = 2;

    final selectedBeamPaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 3;

    for (final element in elements) {
      if (element.type != model.ElementType.beam) continue;
      final a = nodeMap[element.startNodeId];
      final b = nodeMap[element.endNodeId];
      if (a == null || b == null) continue;
      final paint = element.id == selection.elementId ? selectedBeamPaint : beamPaint;
      canvas.drawLine(a, b, paint);
    }

    final nodePaint = Paint()..color = Colors.blueGrey;
    final selectedNodePaint = Paint()..color = Colors.orange;
    final pendingPaint = Paint()..color = Colors.deepOrange;

    for (final node in nodes) {
      final isSelected = node.id == selection.nodeId;
      final isPending = node.id == pendingBeamStartId;
      final paint = isPending ? pendingPaint : (isSelected ? selectedNodePaint : nodePaint);
      canvas.drawCircle(Offset(node.x, node.y), 4, paint);
    }
  }

  void _drawSpacingDimensions(
    Canvas canvas,
    Size size,
    List<GridLine> lines,
    Offset center,
  ) {
    final dimPaint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1;

    final verticals = lines.where((l) => l.axisType == GridAxisType.vertical).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final horizontals = lines.where((l) => l.axisType == GridAxisType.horizontal).toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    const double topY = 80;
    const double leftX = 80;

    for (var i = 0; i < verticals.length - 1; i++) {
      final a = center.dx + verticals[i].position * unitScale;
      final b = center.dx + verticals[i + 1].position * unitScale;
      final mid = (a + b) / 2;
      canvas.drawLine(Offset(a, topY - 6), Offset(a, topY + 6), dimPaint);
      canvas.drawLine(Offset(b, topY - 6), Offset(b, topY + 6), dimPaint);
      canvas.drawLine(Offset(a, topY), Offset(b, topY), dimPaint);
      _drawDimText(canvas, Offset(mid, topY - 18), (verticals[i + 1].position - verticals[i].position).abs());
    }

    for (var i = 0; i < horizontals.length - 1; i++) {
      final a = center.dy - horizontals[i].position * unitScale;
      final b = center.dy - horizontals[i + 1].position * unitScale;
      final mid = (a + b) / 2;
      canvas.drawLine(Offset(leftX - 6, a), Offset(leftX + 6, a), dimPaint);
      canvas.drawLine(Offset(leftX - 6, b), Offset(leftX + 6, b), dimPaint);
      canvas.drawLine(Offset(leftX, a), Offset(leftX, b), dimPaint);
      _drawDimText(canvas, Offset(leftX - 22, mid), (horizontals[i + 1].position - horizontals[i].position).abs(), vertical: true);
    }
  }

  void _drawDimText(Canvas canvas, Offset position, double value, {bool vertical = false}) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: value.toStringAsFixed(2),
        style: const TextStyle(color: Colors.black54, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final offset = vertical
        ? position - Offset(textPainter.width / 2, textPainter.height / 2)
        : position - Offset(textPainter.width / 2, textPainter.height / 2);
    textPainter.paint(canvas, offset);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const double dash = 18;
    const double gap = 10;
    final total = (end - start).distance;
    final direction = (end - start) / total;
    double distance = 0;

    while (distance < total) {
      final p1 = start + direction * distance;
      final p2 = start + direction * (distance + dash).clamp(0, total);
      canvas.drawLine(p1, p2, paint);
      distance += dash + gap;
    }
  }

  void _drawGridLabel(Canvas canvas, Offset labelPos, Offset linePos, String text) {
    final circlePaint = Paint()..color = Colors.white;
    final borderPaint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Leader line
    canvas.drawLine(labelPos, linePos, borderPaint);

    // Circle
    const radius = 12.0;
    canvas.drawCircle(labelPos, radius, circlePaint);
    canvas.drawCircle(labelPos, radius, borderPaint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    final offset = labelPos - Offset(textPainter.width / 2, textPainter.height / 2);
    textPainter.paint(canvas, offset);
  }

  void _drawAxisLabel(Canvas canvas, Offset position, String text) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black54, fontSize: 12, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) {
    if (lines.length != oldDelegate.lines.length) return true;
    if (nodes.length != oldDelegate.nodes.length) return true;
    if (elements.length != oldDelegate.elements.length) return true;
    if (pendingBeamStartId != oldDelegate.pendingBeamStartId) return true;
    if (selection.nodeId != oldDelegate.selection.nodeId || selection.elementId != oldDelegate.selection.elementId) {
      return true;
    }
    for (var i = 0; i < lines.length; i++) {
      final a = lines[i];
      final b = oldDelegate.lines[i];
      if (a.id != b.id || a.position != b.position || a.label != b.label || a.axisType != b.axisType) {
        return true;
      }
    }
    return false;
  }
}
