import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../grids/domain/grid_line.dart';
import '../../grids/presentation/grids_provider.dart';
import '../../levels/domain/level.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../../levels/presentation/levels_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../sections/domain/section.dart';
import '../../sections/presentation/sections_provider.dart';
import '../../../core/providers.dart';
import '../../../core/undo/undo_command.dart';
import '../domain/commands.dart';
import '../domain/topology_actions.dart';
import '../domain/tool_mode.dart';
import 'history_provider.dart';
import 'member_geometry_provider.dart';
import 'element_filter_provider.dart';
import 'draw_member_draft_provider.dart';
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
  Offset? _selectionStartScene;
  Offset? _selectionCurrentScene;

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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _isMultiSelectModifierPressed() {
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    return keys.contains(LogicalKeyboardKey.shiftLeft) ||
        keys.contains(LogicalKeyboardKey.shiftRight) ||
        keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);
  }

  Future<void> _handleTap(
    TapDownDetails details,
    List<GridLine> lines,
    List<Node> nodes,
    List<model.Element> elements,
    Level? activeLevel,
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
      final target = snapEnabled ? _snapToGridIntersection(scenePoint, lines, threshold: 14) : scenePoint;
      final existing = _nearestNode(target, nodes, threshold: 1.5);
      if (existing != null) {
        ref.read(selectionProvider.notifier).selectNodeOnly(existing.id);
        _showMessage('A node already exists at that location.');
        return;
      }
      final node = Node(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        levelId: levelId,
        x: target.dx,
        y: target.dy,
      );
      await history.execute(
        CompositeUndoCommand([
          AddNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, node),
          ...buildAutoGridCommandsForNodes(
            nodes: [node],
            level: activeLevel,
            existingLines: lines,
            gridRepo: ref.read(gridRepositoryProvider),
            projectId: widget.projectId,
          ),
        ]),
      );
      return;
    }

    if (tool == ToolMode.beam) {
      final nearest = _nearestNode(scenePoint, nodes, threshold: 18);
      if (nearest == null) {
        _showMessage('Tap an existing node to define the member path.');
        return;
      }
      ref.read(drawMemberDraftProvider.notifier).pickNode(nearest.id);
      return;
    }

    if (tool == ToolMode.brace) {
      final nearest = _nearestNode(scenePoint, nodes, threshold: 18);
      if (nearest == null) return;

      if (_pendingBeamStartId == null) {
        setState(() => _pendingBeamStartId = nearest.id);
      } else if (_pendingBeamStartId != nearest.id) {
        final nextTag = 'BR${elements.where((e) => e.type == model.ElementType.brace).length + 1}';
        final element = model.Element(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          levelId: levelId,
          type: model.ElementType.brace,
          startNodeId: _pendingBeamStartId!,
          endNodeId: nearest.id,
          tag: nextTag,
          remarks: null,
          section: null,
          material: null,
          width: null,
          height: null,
          thickness: null,
          betaAngle: null,
        );
        await history.execute(AddElementCommand(ref.read(elementRepositoryProvider), widget.projectId, element));
        setState(() => _pendingBeamStartId = null);
      } else {
        setState(() => _pendingBeamStartId = null);
      }
      return;
    }

    if (tool == ToolMode.wall) {
      final intersection = snapEnabled ? _snapToGridIntersection(scenePoint, lines, threshold: 14) : scenePoint;
      final nearest = _nearestNode(intersection, nodes, threshold: 18);
      final startNode = nearest ??
          Node(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            levelId: levelId,
            x: intersection.dx,
            y: intersection.dy,
          );
      if (nearest == null) {
        await history.execute(
          CompositeUndoCommand([
            AddNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, startNode),
            ...buildAutoGridCommandsForNodes(
              nodes: [startNode],
              level: activeLevel,
              existingLines: lines,
              gridRepo: ref.read(gridRepositoryProvider),
              projectId: widget.projectId,
            ),
          ]),
        );
      }

      if (_pendingBeamStartId == null) {
        setState(() => _pendingBeamStartId = startNode.id);
      } else if (_pendingBeamStartId != startNode.id) {
        final nextTag = 'W${elements.where((e) => e.type == model.ElementType.wall).length + 1}';
        final element = model.Element(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          levelId: levelId,
          type: model.ElementType.wall,
          startNodeId: _pendingBeamStartId!,
          endNodeId: startNode.id,
          tag: nextTag,
          remarks: null,
          section: null,
          material: null,
          width: null,
          height: null,
          thickness: null,
          betaAngle: null,
        );
        await history.execute(AddElementCommand(ref.read(elementRepositoryProvider), widget.projectId, element));
        setState(() => _pendingBeamStartId = null);
      } else {
        setState(() => _pendingBeamStartId = null);
      }
      return;
    }

    if (tool == ToolMode.column) {
      final nearest = _nearestNode(scenePoint, nodes, threshold: 18);
      final target = snapEnabled ? _snapToGridIntersection(scenePoint, lines, threshold: 14) : scenePoint;
      final node = nearest ??
          Node(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            levelId: levelId,
            x: target.dx,
            y: target.dy,
          );
      if (nearest == null) {
        await history.execute(
          CompositeUndoCommand([
            AddNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, node),
            ...buildAutoGridCommandsForNodes(
              nodes: [node],
              level: activeLevel,
              existingLines: lines,
              gridRepo: ref.read(gridRepositoryProvider),
              projectId: widget.projectId,
            ),
          ]),
        );
      }

      final nextTag = 'C${elements.where((e) => e.type == model.ElementType.column).length + 1}';
      final column = model.Element(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        levelId: levelId,
        type: model.ElementType.column,
        startNodeId: node.id,
        endNodeId: node.id,
        tag: nextTag,
        remarks: null,
        section: null,
        material: null,
        width: null,
        height: null,
        thickness: null,
        betaAngle: null,
      );
      await history.execute(AddElementCommand(ref.read(elementRepositoryProvider), widget.projectId, column));
      return;
    }

    if (tool == ToolMode.footing) {
      final nearest = _nearestNode(scenePoint, nodes, threshold: 18);
      final target = snapEnabled ? _snapToGridIntersection(scenePoint, lines, threshold: 14) : scenePoint;
      final node = nearest ??
          Node(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            levelId: levelId,
            x: target.dx,
            y: target.dy,
          );
      if (nearest == null) {
        await history.execute(
          CompositeUndoCommand([
            AddNodeCommand(ref.read(nodeRepositoryProvider), widget.projectId, node),
            ...buildAutoGridCommandsForNodes(
              nodes: [node],
              level: activeLevel,
              existingLines: lines,
              gridRepo: ref.read(gridRepositoryProvider),
              projectId: widget.projectId,
            ),
          ]),
        );
      }

      final nextTag = 'F${elements.where((e) => e.type == model.ElementType.footing).length + 1}';
      final footing = model.Element(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        levelId: levelId,
        type: model.ElementType.footing,
        startNodeId: node.id,
        endNodeId: node.id,
        tag: nextTag,
        remarks: null,
        section: null,
        material: null,
        width: 1.2,
        height: 1.2,
        thickness: 0.4,
        betaAngle: null,
      );
      await history.execute(AddElementCommand(ref.read(elementRepositoryProvider), widget.projectId, footing));
      return;
    }

    if (tool == ToolMode.select) {
      final filter = ref.read(elementFilterProvider);
      final candidates = elements.where((e) => filter.contains(e.type)).toList();
      final hitElement = _nearestElement(scenePoint, candidates, nodes, threshold: 10);
      if (hitElement != null) {
        final additive = _isMultiSelectModifierPressed() || ref.read(additiveSelectionProvider);
        if (additive) {
          ref.read(selectionProvider.notifier).toggleElementPreserve(hitElement.id);
        } else {
          ref.read(selectionProvider.notifier).selectElementOnly(hitElement.id);
        }
        return;
      }
      final hitNode = _nearestNode(scenePoint, nodes, threshold: 16);
      if (hitNode != null) {
        final additive = _isMultiSelectModifierPressed() || ref.read(additiveSelectionProvider);
        if (additive) {
          ref.read(selectionProvider.notifier).toggleNodePreserve(hitNode.id);
        } else {
          ref.read(selectionProvider.notifier).selectNodeOnly(hitNode.id);
        }
        return;
      }
      ref.read(selectionProvider.notifier).clear();
    }
  }

  void _handlePanStart(DragStartDetails details, List<Node> nodes) {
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
      ref.read(selectionProvider.notifier).selectNodeOnly(hitNode.id);
      return;
    }

    setState(() {
      _selectionStartScene = scenePoint;
      _selectionCurrentScene = scenePoint;
    });
  }

  void _handlePanUpdate(DragUpdateDetails details, List<GridLine> lines, List<Node> nodes) {
    if (_selectionStartScene != null) {
      final RenderBox box = context.findRenderObject() as RenderBox;
      final local = box.globalToLocal(details.globalPosition);
      final inverse = Matrix4.inverted(_controller.value);
      final scenePoint = MatrixUtils.transformPoint(inverse, local);
      setState(() => _selectionCurrentScene = scenePoint);
      return;
    }
    if (_draggingNodeId == null) return;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final local = box.globalToLocal(details.globalPosition);
    final inverse = Matrix4.inverted(_controller.value);
    final scenePoint = MatrixUtils.transformPoint(inverse, local);
    final snapEnabled = ref.read(snapEnabledProvider);
    final target = snapEnabled ? _snapToGridIntersection(scenePoint, lines, threshold: 14) : scenePoint;

    final node = nodes.firstWhere(
      (n) => n.id == _draggingNodeId,
      orElse: () => const Node(id: '', levelId: '', x: 0, y: 0),
    );
    if (node.id.isEmpty) return;

    final updated = Node(id: node.id, levelId: node.levelId, x: target.dx, y: target.dy);
    ref.read(nodeRepositoryProvider).update(updated, widget.projectId);
  }

  Future<void> _handlePanEnd(
    DragEndDetails details,
    List<GridLine> lines,
    List<Node> nodes,
    List<model.Element> elements,
    Level? activeLevel,
  ) async {
    if (_selectionStartScene != null && _selectionCurrentScene != null) {
      final rect = Rect.fromPoints(_selectionStartScene!, _selectionCurrentScene!);
      if (rect.width > 6 && rect.height > 6) {
        final selectedNodeIds = <String>{};
        for (final node in nodes) {
          if (rect.contains(Offset(node.x, node.y))) {
            selectedNodeIds.add(node.id);
          }
        }

        final nodeMap = {for (final node in nodes) node.id: Offset(node.x, node.y)};
        final selectedElementIds = <String>{};
        for (final element in elements) {
          final a = nodeMap[element.startNodeId];
          final b = nodeMap[element.endNodeId];
          if (a == null) continue;
          final bool hit;
          if (element.type == model.ElementType.column || element.type == model.ElementType.footing) {
            hit = rect.contains(a);
          } else if (b != null) {
            hit = rect.contains(a) ||
                rect.contains(b) ||
                rect.contains(Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2));
          } else {
            hit = false;
          }
          if (hit) {
            selectedElementIds.add(element.id);
          }
        }

        final additive = _isMultiSelectModifierPressed() || ref.read(additiveSelectionProvider);
        if (additive) {
          ref.read(selectionProvider.notifier).add(
                nodeIds: selectedNodeIds,
                elementIds: selectedElementIds,
              );
        } else if (selectedElementIds.isNotEmpty) {
          ref.read(selectionProvider.notifier).replace(elementIds: selectedElementIds);
        } else {
          ref.read(selectionProvider.notifier).replace(nodeIds: selectedNodeIds);
        }
      }
      setState(() {
        _selectionStartScene = null;
        _selectionCurrentScene = null;
      });
      return;
    }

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
      final splitCommands = buildSplitCommandsForMovedNodes(
        movedNodes: [current],
        elements: elements,
        nodes: nodes,
        elementRepo: ref.read(elementRepositoryProvider),
        projectId: widget.projectId,
      );
      for (final command in splitCommands) {
        await command.execute();
      }
      final autoGridCommands = buildAutoGridCommandsForNodes(
        nodes: [current],
        level: activeLevel,
        existingLines: lines,
        gridRepo: ref.read(gridRepositoryProvider),
        projectId: widget.projectId,
      );
      for (final command in autoGridCommands) {
        await command.execute();
      }
      ref.read(historyProvider).record(
            CompositeUndoCommand([
              MoveNodeCommand(
                ref.read(nodeRepositoryProvider),
                widget.projectId,
                _dragStartNode!,
                current,
              ),
              ...splitCommands,
              ...autoGridCommands,
            ]),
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
      final a = nodeMap[element.startNodeId];
      final b = nodeMap[element.endNodeId];
      if (a == null) continue;
      if (element.type == model.ElementType.column) {
        final dist = (a - point).distance;
        if (dist < bestDist) {
          bestDist = dist;
          best = element;
        }
        continue;
      }
      if (b == null) continue;
      final dist = _distancePointToSegment(point, a, b);
      if (dist < bestDist) {
        bestDist = dist;
        best = element;
      }
    }

    return bestDist <= threshold ? best : null;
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
    return bestDist <= threshold ? best : null;
  }

  Offset _snapToGridIntersection(Offset point, List<GridLine> lines, {required double threshold}) {
    final center = const Offset(1000, 1000);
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

    double? snapX;
    double? snapY;
    double bestX = double.infinity;
    double bestY = double.infinity;

    for (final x in verticals) {
      final dist = (point.dx - x).abs();
      if (dist < bestX) {
        bestX = dist;
        snapX = x;
      }
    }

    for (final y in horizontals) {
      final dist = (point.dy - y).abs();
      if (dist < bestY) {
        bestY = dist;
        snapY = y;
      }
    }

    if (snapX != null && snapY != null && bestX <= threshold && bestY <= threshold) {
      return Offset(snapX, snapY);
    }

    return point;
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
    final levelsAsync = ref.watch(levelsProvider(widget.projectId));
    final sectionsAsync = ref.watch(sectionsProvider(widget.projectId));
    final drawDraft = ref.watch(drawMemberDraftProvider);
    final toolMode = ref.watch(toolModeProvider);
    final selection = ref.watch(selectionProvider);
    final filter = ref.watch(elementFilterProvider);
    final showMemberGeometry = ref.watch(showMemberGeometryProvider);

    final lines = gridLinesAsync.value ?? const <GridLine>[];
    final nodes = nodesAsync.value ?? const <Node>[];
    final elements = elementsAsync.value ?? const <model.Element>[];
    final levels = levelsAsync.value ?? const <Level>[];
    final activeLevel = levels.where((level) => level.id == activeLevelId).firstOrNull;
    final sectionMap = sectionsAsync.when(
      data: (sections) => {for (final s in sections) s.id: s},
      loading: () => <String, Section>{},
      error: (err, stack) => <String, Section>{},
    );

    if (gridLinesAsync.hasError || nodesAsync.hasError || elementsAsync.hasError) {
      return Center(
        child: Text(
          'Canvas data error. Check console for details.',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      );
    }

    return GestureDetector(
      onTapDown: (details) => _handleTap(details, lines, nodes, elements, activeLevel, activeLevelId),
      onPanStart: (details) => _handlePanStart(details, nodes),
      onPanUpdate: (details) => _handlePanUpdate(details, lines, nodes),
      onPanEnd: (details) => _handlePanEnd(details, lines, nodes, elements, activeLevel),
      onSecondaryTapDown: (details) async {
        if (selection.elementIds.isEmpty) return;
        final result = await showMenu<String>(
          context: context,
          position: RelativeRect.fromLTRB(
            details.globalPosition.dx,
            details.globalPosition.dy,
            details.globalPosition.dx,
            details.globalPosition.dy,
          ),
          items: const [
            PopupMenuItem(value: 'delete', child: Text('Delete Selected Elements')),
          ],
        );
        if (result == 'delete') {
          for (final id in selection.elementIds) {
            final target = elements.firstWhere(
              (e) => e.id == id,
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
                width: null,
                height: null,
                thickness: null,
                betaAngle: null,
              ),
            );
            if (target.id.isEmpty) continue;
            await ref.read(historyProvider).execute(
                  DeleteElementCommand(
                    ref.read(elementRepositoryProvider),
                    widget.projectId,
                    target,
                  ),
                );
          }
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
            pendingBeamStartId: toolMode == ToolMode.beam ? drawDraft.startNodeId : _pendingBeamStartId,
            pendingWallStartId: null,
            pendingBraceStartId: null,
            draftEndNodeId: toolMode == ToolMode.beam ? drawDraft.endNodeId : null,
            draftMemberType: toolMode == ToolMode.beam ? drawDraft.memberType : null,
            selectionRect: _selectionStartScene != null && _selectionCurrentScene != null
                ? Rect.fromPoints(_selectionStartScene!, _selectionCurrentScene!)
                : null,
            selection: selection,
            sectionsById: sectionMap,
            filter: filter,
            showMemberGeometry: showMemberGeometry,
          ),
        ),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  GridPainter({
    required this.lines,
    required this.nodes,
    required this.elements,
    required this.pendingBeamStartId,
    required this.pendingWallStartId,
    required this.pendingBraceStartId,
    required this.draftEndNodeId,
    required this.draftMemberType,
    required this.selectionRect,
    required this.selection,
    required this.sectionsById,
    required this.filter,
    required this.showMemberGeometry,
  });

  final List<GridLine> lines;
  final List<Node> nodes;
  final List<model.Element> elements;
  final String? pendingBeamStartId;
  final String? pendingWallStartId;
  final String? pendingBraceStartId;
  final String? draftEndNodeId;
  final model.ElementType? draftMemberType;
  final Rect? selectionRect;
  final SelectionState selection;
  final Map<String, Section> sectionsById;
  final Set<model.ElementType> filter;
  final bool showMemberGeometry;
  static const double unitScale = 50;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final gridPaint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1.0;
    final selectionHaloPaint = Paint()
      ..color = Colors.orange.withAlpha(60)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final selectionRectFill = Paint()..color = Colors.orange.withAlpha(30);
    final selectionRectStroke = Paint()
      ..color = Colors.orange
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double circleRadius = 12.0;
    const double labelMargin = circleRadius + 2;

    for (final line in lines) {
      final offset = line.position * unitScale;
      if (line.axisType == GridAxisType.horizontal) {
        final y = center.dy - offset;
        _drawCenterLine(canvas, Offset(0, y), Offset(size.width, y), gridPaint);
        _drawGridLabel(
          canvas,
          labelCenter: Offset(labelMargin, y),
          lineStart: Offset(0, y),
          radius: circleRadius,
          text: line.label,
        );
      } else {
        final x = center.dx + offset;
        _drawCenterLine(canvas, Offset(x, 0), Offset(x, size.height - (labelMargin + circleRadius + 4)), gridPaint);
        _drawGridLabel(
          canvas,
          labelCenter: Offset(x, size.height - labelMargin),
          lineStart: Offset(x, size.height - (labelMargin + circleRadius + 4)),
          radius: circleRadius,
          text: line.label,
        );
      }
    }

    _drawAxisLabel(canvas, Offset(size.width - 24, center.dy - 18), 'X');
    _drawAxisLabel(canvas, Offset(center.dx + 6, size.height - 20), 'Y');
    _drawSpacingDimensions(canvas, size, lines, center);

    final nodeMap = {for (final n in nodes) n.id: Offset(n.x, n.y)};
    final beamPaint = Paint()
      ..color = Colors.blueGrey
      ..strokeWidth = 2;
    final dimBeamPaint = Paint()
      ..color = Colors.blueGrey.withAlpha(70)
      ..strokeWidth = 2;
    final wallPaint = Paint()
      ..color = Colors.blueGrey.shade700
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.square;
    final bracePaint = Paint()
      ..color = Colors.teal.shade700
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final dimWallPaint = Paint()
      ..color = Colors.blueGrey.withAlpha(60)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.square;
    final dimBracePaint = Paint()
      ..color = Colors.teal.withAlpha(90)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final selectedBeamPaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 3;
    final previewPaint = Paint()
      ..color = Colors.deepOrange
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    for (final element in elements) {
      final a = nodeMap[element.startNodeId];
      final b = nodeMap[element.endNodeId];
      if (a == null) continue;
      final isDimmed = !filter.contains(element.type);
      if (element.type == model.ElementType.column) {
        final paint = selection.elementIds.contains(element.id)
            ? selectedBeamPaint
            : (isDimmed ? dimBeamPaint : beamPaint);
        if (selection.elementIds.contains(element.id)) {
          canvas.drawCircle(a, 14, Paint()..color = Colors.orange.withAlpha(40));
        }
        if (showMemberGeometry && !isDimmed && element.width != null && element.height != null) {
          _drawColumnGeometry(canvas, a, element, paint);
        } else {
          _drawColumnSymbol(canvas, a, paint);
        }
        if (!isDimmed) {
          final label = element.tag ?? (element.section != null ? sectionsById[element.section!]?.name : null);
          if (label != null && label.isNotEmpty) {
            _drawBeamLabel(canvas, a + const Offset(12, -12), label);
          }
        }
      } else if (element.type == model.ElementType.footing) {
        final paint = selection.elementIds.contains(element.id)
            ? selectedBeamPaint
            : (isDimmed ? dimBeamPaint : beamPaint);
        if (selection.elementIds.contains(element.id)) {
          canvas.drawCircle(a, 18, Paint()..color = Colors.orange.withAlpha(40));
        }
        if (showMemberGeometry && !isDimmed && element.width != null && element.height != null) {
          _drawFootingGeometry(canvas, a, element, paint);
        } else {
          _drawColumnSymbol(canvas, a, paint);
        }
        if (!isDimmed) {
          final label = element.tag ?? (element.section != null ? sectionsById[element.section!]?.name : null);
          if (label != null && label.isNotEmpty) {
            _drawBeamLabel(canvas, a + const Offset(12, -12), label);
          }
        }
      } else {
        if (b == null) continue;
        final basePaint = switch (element.type) {
          model.ElementType.wall => wallPaint,
          model.ElementType.brace => bracePaint,
          _ => beamPaint,
        };
        final dimPaint = switch (element.type) {
          model.ElementType.wall => dimWallPaint,
          model.ElementType.brace => dimBracePaint,
          _ => dimBeamPaint,
        };
        final isSelected = selection.elementIds.contains(element.id);
        final paint = isSelected ? selectedBeamPaint : (isDimmed ? dimPaint : basePaint);
        if (isSelected) {
          canvas.drawLine(a, b, selectionHaloPaint);
        }
        if (showMemberGeometry && !isDimmed) {
          final thickness = element.type == model.ElementType.wall
              ? (element.thickness ?? element.width ?? 0)
              : (element.width ?? 0);
          if (thickness > 0) {
            _drawMemberGeometry(canvas, a, b, thickness, paint.color);
          } else {
            canvas.drawLine(a, b, paint);
          }
        } else {
          canvas.drawLine(a, b, paint);
        }

        if (!isDimmed) {
          final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
          final label = element.tag ?? (element.section != null ? sectionsById[element.section!]?.name : null);
          if (label != null && label.isNotEmpty) {
            _drawBeamLabel(canvas, mid, label);
          }
        }
      }
    }

    final previewStart = pendingBeamStartId == null ? null : nodeMap[pendingBeamStartId!];
    final previewEnd = draftEndNodeId == null ? null : nodeMap[draftEndNodeId!];
    if (previewStart != null && previewEnd != null) {
      final previewColor = switch (draftMemberType) {
        model.ElementType.wall => Colors.deepPurple,
        model.ElementType.brace => Colors.teal,
        _ => Colors.deepOrange,
      };
      previewPaint.color = previewColor;
      _drawPreviewMember(canvas, previewStart, previewEnd, previewPaint);
    }

    final nodePaint = Paint()..color = Colors.blueGrey;
    final selectedNodePaint = Paint()..color = Colors.orange;
    final pendingPaint = Paint()..color = Colors.deepOrange;

    for (final node in nodes) {
      final isSelected = selection.nodeIds.contains(node.id);
        final isPending =
          node.id == pendingBeamStartId || node.id == pendingWallStartId || node.id == pendingBraceStartId;
      final paint = isPending ? pendingPaint : (isSelected ? selectedNodePaint : nodePaint);
      final centerPoint = Offset(node.x, node.y);
      if (isSelected) {
        canvas.drawCircle(centerPoint, 9, Paint()..color = Colors.orange.withAlpha(35));
        canvas.drawCircle(
          centerPoint,
          6,
          Paint()
            ..color = Colors.orange
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      canvas.drawCircle(centerPoint, isPending ? 5 : 4, paint);
    }

    if (selectionRect != null && selectionRect!.width > 0 && selectionRect!.height > 0) {
      canvas.drawRect(selectionRect!, selectionRectFill);
      canvas.drawRect(selectionRect!, selectionRectStroke);
    }
  }

  void _drawBeamLabel(Canvas canvas, Offset position, String text) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black87, fontSize: 11, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = position - Offset(textPainter.width / 2, textPainter.height / 2);
    final bg = Paint()..color = Colors.white.withAlpha(180);
    canvas.drawRect(offset & textPainter.size, bg);
    textPainter.paint(canvas, offset);
  }

  void _drawColumnSymbol(Canvas canvas, Offset position, Paint paint) {
    const size = 10.0;
    final rect = Rect.fromCenter(center: position, width: size, height: size);
    final fill = Paint()..color = paint.color.withAlpha(200);
    canvas.drawRect(rect, fill);
    canvas.drawRect(rect, paint);
  }

  void _drawColumnGeometry(Canvas canvas, Offset position, model.Element element, Paint paint) {
    final section = element.section != null ? sectionsById[element.section!] : null;
    if (section != null && section.shapeType == 'circular') {
      final diameter = ((element.width ?? element.height) ?? 0) * unitScale;
      if (diameter > 0) {
        final rect = Rect.fromCircle(center: position, radius: diameter / 2);
        final fill = Paint()..color = paint.color.withAlpha(80);
        canvas.drawOval(rect, fill);
        canvas.drawOval(
          rect,
          Paint()
            ..color = paint.color
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke,
        );
        return;
      }
    }
    final width = (element.width ?? 0) * unitScale;
    final height = (element.height ?? 0) * unitScale;
    if (width <= 0 || height <= 0) {
      _drawColumnSymbol(canvas, position, paint);
      return;
    }
    final beta = (element.betaAngle ?? 0) * math.pi / 180.0;
    final cosA = math.cos(beta);
    final sinA = math.sin(beta);
    final halfW = width / 2;
    final halfH = height / 2;
    final corners = <Offset>[
      Offset(-halfW, -halfH),
      Offset(halfW, -halfH),
      Offset(halfW, halfH),
      Offset(-halfW, halfH),
    ].map((corner) {
      final x = corner.dx * cosA - corner.dy * sinA;
      final y = corner.dx * sinA + corner.dy * cosA;
      return position + Offset(x, y);
    }).toList(growable: false);

    final path = Path()..addPolygon(corners, true);
    final fill = Paint()..color = paint.color.withAlpha(80);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, Paint()
      ..color = paint.color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke);
  }

  void _drawFootingGeometry(Canvas canvas, Offset position, model.Element element, Paint paint) {
    final section = element.section != null ? sectionsById[element.section!] : null;
    if (section != null && section.shapeType == 'circular') {
      final diameter = ((element.width ?? element.height) ?? 0) * unitScale;
      if (diameter > 0) {
        final rect = Rect.fromCircle(center: position, radius: diameter / 2);
        final fill = Paint()..color = paint.color.withAlpha(70);
        canvas.drawOval(rect, fill);
        canvas.drawOval(
          rect,
          Paint()
            ..color = paint.color
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke,
        );
        return;
      }
    }

    final width = (element.width ?? 0) * unitScale;
    final height = (element.height ?? 0) * unitScale;
    if (width <= 0 || height <= 0) {
      _drawColumnSymbol(canvas, position, paint);
      return;
    }
    final rect = Rect.fromCenter(center: position, width: width, height: height);
    final fill = Paint()..color = paint.color.withAlpha(60);
    canvas.drawRect(rect, fill);
    canvas.drawRect(
      rect,
      Paint()
        ..color = paint.color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawMemberGeometry(Canvas canvas, Offset a, Offset b, double memberWidth, Color color) {
    final length = (b - a).distance;
    if (length == 0) return;
    final normal = Offset(-(b.dy - a.dy) / length, (b.dx - a.dx) / length);
    final half = normal * (memberWidth * unitScale / 2);
    final path = Path()
      ..addPolygon([a + half, b + half, b - half, a - half], true);
    canvas.drawPath(path, Paint()..color = color.withAlpha(80));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawSpacingDimensions(Canvas canvas, Size size, List<GridLine> lines, Offset center) {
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
      _drawDimText(canvas, Offset(leftX - 22, mid), (horizontals[i + 1].position - horizontals[i].position).abs());
    }
  }

  void _drawDimText(Canvas canvas, Offset position, double value) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: value.toStringAsFixed(2),
        style: const TextStyle(color: Colors.black54, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, position - Offset(textPainter.width / 2, textPainter.height / 2));
  }

  void _drawCenterLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const double dashLong = 18;
    const double gapLong = 6;
    const double dashShort = 6;
    const double gapShort = 6;
    final total = (end - start).distance;
    if (total == 0) return;
    final direction = (end - start) / total;
    final pattern = <double>[dashLong, gapLong, dashShort, gapShort];
    final period = pattern.reduce((a, b) => a + b);
    final mid = total / 2;
    final offset = (period - (mid % period)) % period;
    double distance = -offset;
    int index = 0;

    while (distance < total) {
      final length = pattern[index % pattern.length];
      if (index % 2 == 0) {
        final p1 = start + direction * distance;
        final p2 = start + direction * (distance + length).clamp(0, total);
        if (distance + length > 0) {
          canvas.drawLine(p1, p2, paint);
        }
      }
      distance += length;
      index++;
    }
  }

  void _drawGridLabel(Canvas canvas, {required Offset labelCenter, required Offset lineStart, required double radius, required String text}) {
    final circlePaint = Paint()..color = Colors.white;
    final borderPaint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final dir = labelCenter - lineStart;
    final len = dir.distance;
    if (len > radius + 2) {
      final unit = dir / len;
      final lineEnd = labelCenter - unit * radius;
      canvas.drawLine(lineStart, lineEnd, borderPaint);
    }
    canvas.drawCircle(labelCenter, radius, circlePaint);
    canvas.drawCircle(labelCenter, radius, borderPaint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    textPainter.paint(canvas, labelCenter - Offset(textPainter.width / 2, textPainter.height / 2));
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
    return lines != oldDelegate.lines ||
        nodes != oldDelegate.nodes ||
        elements != oldDelegate.elements ||
        sectionsById != oldDelegate.sectionsById ||
        pendingBeamStartId != oldDelegate.pendingBeamStartId ||
        pendingWallStartId != oldDelegate.pendingWallStartId ||
        pendingBraceStartId != oldDelegate.pendingBraceStartId ||
        draftEndNodeId != oldDelegate.draftEndNodeId ||
        draftMemberType != oldDelegate.draftMemberType ||
        selectionRect != oldDelegate.selectionRect ||
        showMemberGeometry != oldDelegate.showMemberGeometry ||
        selection.nodeIds != oldDelegate.selection.nodeIds ||
        selection.elementIds != oldDelegate.selection.elementIds ||
        filter != oldDelegate.filter;
  }

  void _drawPreviewMember(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dash = 12.0;
    const gap = 7.0;
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) return;
    final direction = delta / length;
    var progress = 0.0;
    while (progress < length) {
      final segmentStart = start + direction * progress;
      final segmentEnd = start + direction * math.min(progress + dash, length);
      canvas.drawLine(segmentStart, segmentEnd, paint);
      progress += dash + gap;
    }
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
