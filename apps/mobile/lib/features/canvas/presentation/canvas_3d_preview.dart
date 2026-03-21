import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart' as model;
import '../../elements/presentation/elements_provider.dart';
import '../../grids/domain/grid_line.dart';
import '../../grids/presentation/grids_provider.dart';
import '../../levels/presentation/levels_provider.dart';
import '../../nodes/domain/node.dart';
import '../../nodes/presentation/nodes_provider.dart';
import '../../sections/domain/section.dart';
import '../../sections/presentation/sections_provider.dart';
import 'member_geometry_provider.dart';

class Canvas3DPreview extends ConsumerStatefulWidget {
  final String projectId;

  const Canvas3DPreview({super.key, required this.projectId});

  @override
  ConsumerState<Canvas3DPreview> createState() => _Canvas3DPreviewState();
}

class _Canvas3DPreviewState extends ConsumerState<Canvas3DPreview> {
  // Default to a flatter engineering view: X horizontal, reduced yaw to avoid plane twist.
  // Default to true 3D isometric-like view (depth visible).
  double _rotX = -0.6154797086703874;
  double _rotY = -0.7853981633974483;
  double _scale = 0.75;
  Offset _pan = Offset.zero;
  bool _autoFitPending = true;
  Size? _lastSize;
  _Bounds? _lastBounds;
  _NavMode _mode = _NavMode.orbit;
  late double _startRotX;
  late double _startRotY;
  late double _startScale;
  late Offset _startPan;

  @override
  Widget build(BuildContext context) {
    final levelsAsync = ref.watch(levelsProvider(widget.projectId));
    final gridLines = ref.watch(gridLinesProvider(widget.projectId)).value ?? const <GridLine>[];
    final sections = ref.watch(sectionsProvider(widget.projectId)).value ?? const <Section>[];
    final showMemberGeometry = ref.watch(showMemberGeometryProvider);

    return levelsAsync.when(
      data: (levels) {
        if (levels.isEmpty) {
          return const Center(child: Text('No levels to display'));
        }

        final nodeFutures = [
          for (final level in levels)
            ref.watch(nodesProvider(NodeQuery(projectId: widget.projectId, levelId: level.id)).future),
        ];
        final elementFutures = [
          for (final level in levels)
            ref.watch(elementsProvider(ElementQuery(projectId: widget.projectId, levelId: level.id)).future),
        ];

        return FutureBuilder<List<dynamic>>(
          future: Future.wait([
            Future.wait(nodeFutures),
            Future.wait(elementFutures),
          ]),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final nodeLists = snapshot.data![0] as List<List<Node>>;
            final elementLists = snapshot.data![1] as List<List<model.Element>>;

            final nodes = nodeLists.expand((list) => list).toList();
            final elements = elementLists.expand((list) => list).toList();

            final levelZ = {
              for (final level in levels) level.id: level.elevation,
            };
            final sectionsById = {for (final section in sections) section.id: section};
            final scene = _buildScene(nodes, elements, levelZ, gridLines, sectionsById);

            return LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 900;
                return Stack(
                  children: [
                    GestureDetector(
                      onScaleStart: (details) {
                        _startRotX = _rotX;
                        _startRotY = _rotY;
                        _startScale = _scale;
                        _startPan = _pan;
                        _autoFitPending = false;
                      },
                  onScaleUpdate: (details) {
                    setState(() {
                      if (_mode == _NavMode.orbit) {
                        if (details.pointerCount >= 2) {
                          _scale = (_startScale * details.scale).clamp(0.5, 3.0);
                        } else {
                          _rotY = _startRotY + details.focalPointDelta.dx * 0.01;
                          _rotX = _startRotX + details.focalPointDelta.dy * 0.01;
                        }
                      } else if (_mode == _NavMode.pan) {
                        _pan = _startPan + details.focalPointDelta;
                      } else if (_mode == _NavMode.zoom) {
                        _scale = (_startScale * details.scale).clamp(0.5, 3.0);
                      }
                    });
                  },
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            _lastSize = Size(constraints.maxWidth, constraints.maxHeight);
                            final boundsChanged = _lastBounds == null ||
                                _lastBounds!.minX != scene.bounds.minX ||
                                _lastBounds!.maxX != scene.bounds.maxX ||
                                _lastBounds!.minY != scene.bounds.minY ||
                                _lastBounds!.maxY != scene.bounds.maxY ||
                                _lastBounds!.minZ != scene.bounds.minZ ||
                                _lastBounds!.maxZ != scene.bounds.maxZ;
                            if (boundsChanged) {
                              _lastBounds = scene.bounds;
                              _autoFitPending = true;
                            }
                            if (_autoFitPending) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                _applyAutoFit(scene);
                              });
                            }
                            return ClipRect(
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Color(0xFF1F2328), Color(0xFF171A1E)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: CustomPaint(
                                  size: Size(constraints.maxWidth, constraints.maxHeight),
                                  painter: _Preview3DPainter(
                                    rotX: _rotX,
                                    rotY: _rotY,
                                    scale: _scale,
                                    pan: _pan,
                                    scene: scene,
                                    showMemberGeometry: showMemberGeometry,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ),
                    Positioned(
                      left: 16,
                      top: 16,
                      child: _SceneStatus(scene: scene),
                    ),
                    Positioned(
                      left: 16,
                      top: compact ? 64 : 96,
                    child: _ToolRail(
                      compact: compact,
                      mode: _mode,
                      onModeChanged: (value) => setState(() => _mode = value),
                        onReset: () => setState(() {
                        _rotX = -0.6154797086703874;
                        _rotY = -0.7853981633974483;
                          _scale = 0.75;
                          _pan = Offset.zero;
                          _autoFitPending = true;
                        }),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      top: 16,
                      child: _ViewCube(
                        compact: compact,
                        onTop: () => setState(() {
                          _rotX = -0.6154797086703874;
                          _rotY = -0.7853981633974483;
                        }),
                        onFront: () => setState(() {
                          _rotX = 0;
                          _rotY = 0;
                        }),
                        onIso: () => setState(() {
                          _rotX = -math.pi / 2;
                          _rotY = 0;
                          _autoFitPending = true;
                        }),
                      ),
                    ),
                      Positioned(
                        left: 16,
                        bottom: 16,
                        child: _AxisGizmo(
                          onIso: () => setState(() {
                            _rotX = -0.6154797086703874;
                            _rotY = -0.7853981633974483;
                            _autoFitPending = true;
                          }),
                        ),
                      ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: _ViewHint(compact: compact),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('3D error: $err')),
    );
  }

  void _applyAutoFit(_Scene scene) {
    final size = _lastSize;
    if (size == null) return;

    final b = scene.bounds;
    final corners = <_Vec3>[
      _Vec3(b.minX, b.minY, b.minZ),
      _Vec3(b.minX, b.minY, b.maxZ),
      _Vec3(b.minX, b.maxY, b.minZ),
      _Vec3(b.minX, b.maxY, b.maxZ),
      _Vec3(b.maxX, b.minY, b.minZ),
      _Vec3(b.maxX, b.minY, b.maxZ),
      _Vec3(b.maxX, b.maxY, b.minZ),
      _Vec3(b.maxX, b.maxY, b.maxZ),
    ];

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    for (final c in corners) {
      final p = _projectTo2D(c, _rotX, _rotY);
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }

    final width = maxX - minX;
    final height = maxY - minY;
    if (width <= 0 || height <= 0) return;

    const padding = 0.85;
    final fitScale = math.min(size.width / width, size.height / height) * padding;
    final center = Offset((minX + maxX) / 2, (minY + maxY) / 2);

    setState(() {
      _scale = fitScale.clamp(0.2, 5.0);
      _pan = -center * _scale;
      _autoFitPending = false;
    });
  }

  Offset _projectTo2D(_Vec3 v, double rx, double ry) {
    final cosX = math.cos(rx);
    final sinX = math.sin(rx);
    final cosY = math.cos(ry);
    final sinY = math.sin(ry);

    double y = v.z * cosX - v.y * sinX;
    double z = v.z * sinX + v.y * cosX;
    double x = v.x * cosY + z * sinY;
    z = -v.x * sinY + z * cosY;

    // Orthographic projection for clean wireframe look (no perspective).
    return Offset(x, -y);
  }
}

class _Preview3DPainter extends CustomPainter {
  _Preview3DPainter({
    required this.rotX,
    required this.rotY,
    required this.scale,
    required this.pan,
    required this.scene,
    required this.showMemberGeometry,
  });

  final double rotX;
  final double rotY;
  final double scale;
  final Offset pan;
  final _Scene scene;
  final bool showMemberGeometry;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.translate(center.dx + pan.dx, center.dy + pan.dy);
    canvas.scale(scale, scale);

    _drawGridLines(canvas, scene);
    _drawGridLabels(canvas, scene);
    _drawGridDimensions(canvas, scene);
    _drawAxis(canvas);
    _drawElements(canvas, scene);
    _drawNodes(canvas, scene);
  }

  void _drawLine3D(Canvas canvas, Paint paint, _Vec3 a, _Vec3 b, double rx, double ry, [Color? color]) {
    final pa = _project(a, rx, ry);
    final pb = _project(b, rx, ry);
    final p = Paint()
      ..color = color ?? paint.color
      ..strokeWidth = paint.strokeWidth
      ..style = paint.style;
    canvas.drawLine(pa, pb, p);
  }

  Offset _project(_Vec3 v, double rx, double ry) {
    final cosX = math.cos(rx);
    final sinX = math.sin(rx);
    final cosY = math.cos(ry);
    final sinY = math.sin(ry);

    // Treat Z as vertical axis, Y as depth axis for structural conventions.
    double y = v.z * cosX - v.y * sinX;
    double z = v.z * sinX + v.y * cosX;
    double x = v.x * cosY + z * sinY;
    z = -v.x * sinY + z * cosY;

    // Orthographic projection for auto-fit calculations.
    return Offset(x, -y);
  }

  @override
  bool shouldRepaint(covariant _Preview3DPainter oldDelegate) {
    return rotX != oldDelegate.rotX ||
        rotY != oldDelegate.rotY ||
        scale != oldDelegate.scale ||
        pan != oldDelegate.pan ||
        scene != oldDelegate.scene ||
        showMemberGeometry != oldDelegate.showMemberGeometry;
  }

  void _drawAxis(Canvas canvas) {
    final origin = _project(const _Vec3(0, 0, 0), rotX, rotY);
    const double axisLen = 120;
    final paintX = Paint()
      ..color = Colors.red
      ..strokeWidth = 2;
    final paintY = Paint()
      ..color = Colors.green
      ..strokeWidth = 2;
    final paintZ = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2;

    final endX = origin + const Offset(axisLen, 0);
    final endY = origin + const Offset(axisLen * 0.7, -axisLen * 0.7);
    final endZ = origin + const Offset(0, -axisLen);
    canvas.drawLine(origin, endX, paintX);
    canvas.drawLine(origin, endY, paintY);
    canvas.drawLine(origin, endZ, paintZ);

    _drawAxisLabel(canvas, endX, 'X', Colors.red);
    _drawAxisLabel(canvas, endY + const Offset(10, -6), 'Y', Colors.green);
    _drawAxisLabel(canvas, endZ, 'Z', Colors.blue);
  }

  void _drawAxisLabel(Canvas canvas, Offset end, String text, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = end + Offset(-painter.width / 2, -painter.height / 2);
    painter.paint(canvas, offset);
  }

  void _drawElements(Canvas canvas, _Scene scene) {
    final beamPaint = Paint()
      ..color = Colors.blueGrey
      ..strokeWidth = 2;
    final bracePaint = Paint()
      ..color = Colors.tealAccent.shade200
      ..strokeWidth = 2;
    final wallPaint = Paint()
      ..color = Colors.blueGrey.shade700
      ..strokeWidth = 3;
    final columnPaint = Paint()
      ..color = Colors.blueGrey
      ..strokeWidth = 2;
    final footingPaint = Paint()
      ..color = Colors.amber.shade300
      ..strokeWidth = 2;

    for (final seg in scene.segments) {
      final paint = switch (seg.type) {
        model.ElementType.wall => wallPaint,
        model.ElementType.column => columnPaint,
        model.ElementType.brace => bracePaint,
        model.ElementType.footing => footingPaint,
        _ => beamPaint,
      };
      if (showMemberGeometry && _drawSegmentGeometry(canvas, seg, paint.color)) {
        continue;
      }
      if (showMemberGeometry) {
        final width = switch (seg.type) {
          model.ElementType.wall => (seg.thickness ?? 0),
          model.ElementType.column => math.max(seg.width ?? 0, seg.height ?? 0),
          _ => (seg.width ?? 0),
        };
        paint.strokeWidth = width > 0 ? math.max(2, width / 18) : paint.strokeWidth;
      }
      _drawLine3D(canvas, paint, seg.a, seg.b, rotX, rotY);
    }
  }

  bool _drawSegmentGeometry(Canvas canvas, _Segment seg, Color color) {
    if (seg.type == model.ElementType.column) {
      if (seg.shapeType == 'circular') {
        final diameter = (seg.width ?? seg.height ?? 0);
        if (diameter > 0) {
          _drawCircularColumn(canvas, seg.a, seg.b, diameter, color);
          return true;
        }
      }

      final width = seg.width ?? 0;
      final depth = seg.height ?? 0;
      if (width > 0 && depth > 0) {
        _drawRectangularColumn(canvas, seg.a, seg.b, width, depth, color);
        return true;
      }
      return false;
    }

    if (seg.type == model.ElementType.footing) {
      final width = seg.width ?? 0;
      final depth = seg.height ?? 0;
      final thickness = seg.thickness ?? 0.4;
      if (width > 0 && depth > 0) {
        if (seg.shapeType == 'circular') {
          _drawCircularFooting(canvas, seg.a, width, thickness, color);
        } else {
          _drawRectangularFooting(canvas, seg.a, width, depth, thickness, color);
        }
        return true;
      }
      return false;
    }

    final memberWidth = seg.type == model.ElementType.wall ? (seg.thickness ?? 0) : (seg.width ?? 0);
    final memberDepth = seg.height ?? 0;
    if (memberWidth > 0 && memberDepth > 0) {
      _drawPrismaticMember(canvas, seg.a, seg.b, memberWidth, memberDepth, color);
      return true;
    }
    return false;
  }

  void _drawCircularColumn(Canvas canvas, _Vec3 a, _Vec3 b, double diameter, Color color) {
    final radius = diameter / 2;
    final bottom = _circlePoints(a, radius);
    final top = _circlePoints(b, radius);
    _drawLoop(canvas, bottom, color);
    _drawLoop(canvas, top, color);
    for (var i = 0; i < bottom.length; i += 4) {
      _drawLine3D(
        canvas,
        Paint()..color = color..strokeWidth = 1.2,
        bottom[i],
        top[i],
        rotX,
        rotY,
      );
    }
  }

  void _drawRectangularColumn(Canvas canvas, _Vec3 a, _Vec3 b, double width, double depth, Color color) {
    final halfW = width / 2;
    final halfD = depth / 2;
    final bottom = [
      _Vec3(a.x - halfW, a.y - halfD, a.z),
      _Vec3(a.x + halfW, a.y - halfD, a.z),
      _Vec3(a.x + halfW, a.y + halfD, a.z),
      _Vec3(a.x - halfW, a.y + halfD, a.z),
    ];
    final top = [
      _Vec3(b.x - halfW, b.y - halfD, b.z),
      _Vec3(b.x + halfW, b.y - halfD, b.z),
      _Vec3(b.x + halfW, b.y + halfD, b.z),
      _Vec3(b.x - halfW, b.y + halfD, b.z),
    ];
    _drawLoop(canvas, bottom, color);
    _drawLoop(canvas, top, color);
    for (var i = 0; i < 4; i++) {
      _drawLine3D(
        canvas,
        Paint()..color = color..strokeWidth = 1.2,
        bottom[i],
        top[i],
        rotX,
        rotY,
      );
    }
  }

  void _drawRectangularFooting(Canvas canvas, _Vec3 center, double width, double depth, double thickness, Color color) {
    final topZ = center.z;
    final bottomZ = center.z - (thickness * 50);
    final halfW = width / 2;
    final halfD = depth / 2;
    final top = [
      _Vec3(center.x - halfW, center.y - halfD, topZ),
      _Vec3(center.x + halfW, center.y - halfD, topZ),
      _Vec3(center.x + halfW, center.y + halfD, topZ),
      _Vec3(center.x - halfW, center.y + halfD, topZ),
    ];
    final bottom = [
      _Vec3(center.x - halfW, center.y - halfD, bottomZ),
      _Vec3(center.x + halfW, center.y - halfD, bottomZ),
      _Vec3(center.x + halfW, center.y + halfD, bottomZ),
      _Vec3(center.x - halfW, center.y + halfD, bottomZ),
    ];
    _drawLoop(canvas, top, color);
    _drawLoop(canvas, bottom, color.withAlpha(180));
    for (var i = 0; i < 4; i++) {
      _drawLine3D(canvas, Paint()..color = color..strokeWidth = 1.2, top[i], bottom[i], rotX, rotY);
    }
  }

  void _drawCircularFooting(Canvas canvas, _Vec3 center, double diameter, double thickness, Color color) {
    final radius = diameter / 2;
    final bottomCenter = _Vec3(center.x, center.y, center.z - (thickness * 50));
    final top = _circlePoints(center, radius);
    final bottom = _circlePoints(bottomCenter, radius);
    _drawLoop(canvas, top, color);
    _drawLoop(canvas, bottom, color.withAlpha(180));
    for (var i = 0; i < top.length; i += 4) {
      _drawLine3D(canvas, Paint()..color = color..strokeWidth = 1.2, top[i], bottom[i], rotX, rotY);
    }
  }

  void _drawPrismaticMember(Canvas canvas, _Vec3 a, _Vec3 b, double width, double depth, Color color) {
    final direction = _Vec3(b.x - a.x, b.y - a.y, b.z - a.z);
    final planLength = math.sqrt(direction.x * direction.x + direction.y * direction.y);
    if (planLength == 0) {
      _drawLine3D(canvas, Paint()..color = color..strokeWidth = 2, a, b, rotX, rotY);
      return;
    }

    final nx = -direction.y / planLength;
    final ny = direction.x / planLength;
    final halfW = width / 2;
    final halfD = depth / 2;

    final cornersA = [
      _Vec3(a.x + nx * halfW, a.y + ny * halfW, a.z - halfD),
      _Vec3(a.x - nx * halfW, a.y - ny * halfW, a.z - halfD),
      _Vec3(a.x - nx * halfW, a.y - ny * halfW, a.z + halfD),
      _Vec3(a.x + nx * halfW, a.y + ny * halfW, a.z + halfD),
    ];
    final cornersB = [
      _Vec3(b.x + nx * halfW, b.y + ny * halfW, b.z - halfD),
      _Vec3(b.x - nx * halfW, b.y - ny * halfW, b.z - halfD),
      _Vec3(b.x - nx * halfW, b.y - ny * halfW, b.z + halfD),
      _Vec3(b.x + nx * halfW, b.y + ny * halfW, b.z + halfD),
    ];

    _drawLoop(canvas, cornersA, color);
    _drawLoop(canvas, cornersB, color);
    for (var i = 0; i < 4; i++) {
      _drawLine3D(
        canvas,
        Paint()..color = color..strokeWidth = 1.2,
        cornersA[i],
        cornersB[i],
        rotX,
        rotY,
      );
    }
  }

  List<_Vec3> _circlePoints(_Vec3 center, double radius, {int steps = 16}) {
    return [
      for (var i = 0; i < steps; i++)
        _Vec3(
          center.x + math.cos((math.pi * 2 * i) / steps) * radius,
          center.y + math.sin((math.pi * 2 * i) / steps) * radius,
          center.z,
        ),
    ];
  }

  void _drawLoop(Canvas canvas, List<_Vec3> points, Color color) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = color.withAlpha(220)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < points.length; i++) {
      final next = (i + 1) % points.length;
      _drawLine3D(canvas, paint, points[i], points[next], rotX, rotY);
    }
  }

  void _drawGridLines(Canvas canvas, _Scene scene) {
    if (scene.gridSegments.isEmpty) return;
    final gridPaint = Paint()
      ..color = Colors.white60
      ..strokeWidth = 1.2;
    final origin = _project(const _Vec3(0, 0, 0), rotX, rotY);
    const xDir = Offset(1, 0);
    const yDir = Offset(0.7, -0.7);
    final spanX = (scene.bounds.maxX - scene.bounds.minX).abs();
    final spanY = (scene.bounds.maxY - scene.bounds.minY).abs();
    final farLen = math.max(spanX, spanY).clamp(200, 5000) * 2.0;
    final halfLen = math.max(spanX, spanY) * 0.6;
    const labelClear = 14.0;

    for (final seg in scene.gridSegments) {
      if ((seg.a.x - seg.b.x).abs() < 0.0001) {
        final offset = seg.a.x;
        final center = origin + xDir * offset;
        final start = center - yDir * (halfLen - labelClear);
        final end = center + yDir * farLen;
        _drawCenterLine2D(canvas, start, end, gridPaint);
      } else if ((seg.a.y - seg.b.y).abs() < 0.0001) {
        final offset = seg.a.y;
        final center = origin + yDir * offset;
        final start = center - xDir * (halfLen - labelClear);
        final end = center + xDir * farLen;
        _drawCenterLine2D(canvas, start, end, gridPaint);
      }
    }
  }

  void _drawGridLabels(Canvas canvas, _Scene scene) {
    if (scene.gridLabels.isEmpty) return;
    final origin = _project(const _Vec3(0, 0, 0), rotX, rotY);
    const xDir = Offset(1, 0);
    const yDir = Offset(0.7, -0.7);
    final spanX = (scene.bounds.maxX - scene.bounds.minX).abs();
    final spanY = (scene.bounds.maxY - scene.bounds.minY).abs();
    final labelLen = math.max(spanX, spanY) * 0.6;
    for (final label in scene.gridLabels) {
      final p = label.axisType == GridAxisType.vertical
          ? (origin + xDir * label.position.x + yDir * labelLen)
          : (origin + yDir * label.position.y - xDir * labelLen);
      final circlePaint = Paint()..color = Colors.white;
      final borderPaint = Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      canvas.drawCircle(p, 9, circlePaint);
      canvas.drawCircle(p, 9, borderPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: label.text,
          style: const TextStyle(color: Colors.black87, fontSize: 9, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final offset = p - Offset(textPainter.width / 2, textPainter.height / 2);
      textPainter.paint(canvas, offset);
    }
  }

  void _drawGridDimensions(Canvas canvas, _Scene scene) {
    final verticals = scene.gridLabels.where((label) => label.axisType == GridAxisType.vertical).toList()
      ..sort((a, b) => a.position.x.compareTo(b.position.x));
    final horizontals = scene.gridLabels.where((label) => label.axisType == GridAxisType.horizontal).toList()
      ..sort((a, b) => a.position.y.compareTo(b.position.y));

    if (verticals.length < 2 && horizontals.length < 2) return;

    final dimPaint = Paint()
      ..color = Colors.white54
      ..strokeWidth = 1;
    const xDir = Offset(1, 0);
    const yDir = Offset(0.7, -0.7);
    final origin = _project(const _Vec3(0, 0, 0), rotX, rotY);

    if (verticals.length >= 2) {
      final maxHorizontalOffset = horizontals.isEmpty
          ? 0.0
          : horizontals.map((label) => label.position.y).reduce(math.max);
      final base = origin + yDir * (maxHorizontalOffset + 70);
      for (var i = 0; i < verticals.length - 1; i++) {
        final a = base + xDir * verticals[i].position.x;
        final b = base + xDir * verticals[i + 1].position.x;
        _drawLinearDimension(canvas, a, b, dimPaint, (verticals[i + 1].position.x - verticals[i].position.x).abs());
      }
    }

    if (horizontals.length >= 2) {
      final minVerticalOffset = verticals.isEmpty
          ? 0.0
          : verticals.map((label) => label.position.x).reduce(math.min);
      final base = origin + xDir * (minVerticalOffset - 70);
      for (var i = 0; i < horizontals.length - 1; i++) {
        final a = base + yDir * horizontals[i].position.y;
        final b = base + yDir * horizontals[i + 1].position.y;
        _drawLinearDimension(canvas, a, b, dimPaint, (horizontals[i + 1].position.y - horizontals[i].position.y).abs());
      }
    }
  }

  void _drawLinearDimension(Canvas canvas, Offset a, Offset b, Paint paint, double value) {
    final direction = b - a;
    final length = direction.distance;
    if (length == 0) return;

    final unit = direction / length;
    final normal = Offset(-unit.dy, unit.dx);
    const tick = 8.0;
    canvas.drawLine(a, b, paint);
    canvas.drawLine(a - normal * tick, a + normal * tick, paint);
    canvas.drawLine(b - normal * tick, b + normal * tick, paint);

    final labelPos = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2) + normal * 14;
    final textPainter = TextPainter(
      text: TextSpan(
        text: (value / 50.0).toStringAsFixed(2),
        style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, labelPos - Offset(textPainter.width / 2, textPainter.height / 2));
  }

  void _drawCenterLine2D(Canvas canvas, Offset start, Offset end, Paint paint) {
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

  void _drawNodes(Canvas canvas, _Scene scene) {
    if (scene.points.isEmpty) return;
    final paint = Paint()..color = Colors.blueGrey.shade700;
    for (final p in scene.points) {
      final proj = _project(p, rotX, rotY);
      canvas.drawCircle(proj, 2.5, paint);
    }
  }
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}

class _Segment {
  const _Segment(
    this.a,
    this.b,
    this.type, {
    this.width,
    this.height,
    this.thickness,
    this.sectionSource,
    this.shapeType,
    this.label,
  });

  final _Vec3 a;
  final _Vec3 b;
  final model.ElementType type;
  final double? width;
  final double? height;
  final double? thickness;
  final String? sectionSource;
  final String? shapeType;
  final String? label;
}

class _Label3D {
  const _Label3D(this.position, this.text, this.axisType);

  final _Vec3 position;
  final String text;
  final GridAxisType axisType;
}

class _Bounds {
  const _Bounds({
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
    required this.minZ,
    required this.maxZ,
  });

  final double minX;
  final double maxX;
  final double minY;
  final double maxY;
  final double minZ;
  final double maxZ;
}

class _Scene {
  const _Scene({
    required this.segments,
    required this.points,
    required this.gridSegments,
    required this.gridLabels,
    required this.bounds,
  });

  final List<_Segment> segments;
  final List<_Vec3> points;
  final List<_Segment> gridSegments;
  final List<_Label3D> gridLabels;
  final _Bounds bounds;
}

_Scene _buildScene(
  List<Node> nodes,
  List<model.Element> elements,
  Map<String, double> levelZ,
  List<GridLine> gridLines,
  Map<String, Section> sectionsById,
) {
  const unitScale = 50.0;
  const defaultColumnHeight = 3.0;

  final nodeMap = {
    for (final n in nodes)
      n.id: _Vec3(n.x, n.y, (levelZ[n.levelId] ?? 0.0) * unitScale),
  };

  final segments = <_Segment>[];
  final points = <_Vec3>[...nodeMap.values];
  final gridSegments = <_Segment>[];
  final gridLabels = <_Label3D>[];

  for (final e in elements) {
    final a = nodeMap[e.startNodeId];
    final b = nodeMap[e.endNodeId];
    final section = e.section == null ? null : sectionsById[e.section!];
    if (a == null) continue;
    if (e.type == model.ElementType.column) {
      final height = (e.height ?? defaultColumnHeight) * unitScale;
      segments.add(
        _Segment(
          a,
          _Vec3(a.x, a.y, a.z + height),
          e.type,
          width: e.width,
          height: e.height,
          thickness: e.thickness,
          sectionSource: section?.sectionSource,
          shapeType: section?.shapeType,
          label: section?.name,
        ),
      );
      continue;
    }
    if (b == null) continue;
    segments.add(
      _Segment(
        a,
        b,
        e.type,
        width: e.width,
        height: e.height,
        thickness: e.thickness,
        sectionSource: section?.sectionSource,
        shapeType: section?.shapeType,
        label: section?.name,
      ),
    );
  }

  if (segments.isEmpty && points.isEmpty && gridLines.isEmpty) {
    return const _Scene(
      segments: [],
      points: [],
      gridSegments: [],
      gridLabels: [],
      bounds: _Bounds(minX: -300, maxX: 300, minY: -300, maxY: 300, minZ: 0, maxZ: 300),
    );
  }

  double minX = double.infinity, maxX = double.negativeInfinity;
  double minY = double.infinity, maxY = double.negativeInfinity;
  double minZ = double.infinity, maxZ = double.negativeInfinity;

  void updateBounds(_Vec3 v) {
    minX = math.min(minX, v.x);
    maxX = math.max(maxX, v.x);
    minY = math.min(minY, v.y);
    maxY = math.max(maxY, v.y);
    minZ = math.min(minZ, v.z);
    maxZ = math.max(maxZ, v.z);
  }

  for (final seg in segments) {
    updateBounds(seg.a);
    updateBounds(seg.b);
  }

  for (final p in points) {
    updateBounds(p);
  }

  if (minX == double.infinity || minY == double.infinity) {
    minX = -300;
    maxX = 300;
    minY = -300;
    maxY = 300;
    minZ = 0;
    maxZ = 300;
  }

  final extentX = math.max(maxX.abs(), minX.abs());
  final extentY = math.max(maxY.abs(), minY.abs());

  final verticals = gridLines.where((g) => g.axisType == GridAxisType.vertical).toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  final horizontals = gridLines.where((g) => g.axisType == GridAxisType.horizontal).toList()
    ..sort((a, b) => a.position.compareTo(b.position));

  double minXLine;
  double maxXLine;
  if (verticals.length >= 2) {
    minXLine = verticals.first.position * unitScale;
    maxXLine = verticals.last.position * unitScale;
  } else {
    minXLine = -extentX;
    maxXLine = extentX;
  }

  double minYLine;
  double maxYLine;
  if (horizontals.length >= 2) {
    minYLine = horizontals.first.position * unitScale;
    maxYLine = horizontals.last.position * unitScale;
  } else {
    minYLine = -extentY;
    maxYLine = extentY;
  }

  for (final line in gridLines) {
    final offset = line.position * unitScale;
    if (line.axisType == GridAxisType.vertical) {
      final x = offset;
      gridSegments.add(
        _Segment(
          _Vec3(x, minYLine, 0),
          _Vec3(x, maxYLine, 0),
          model.ElementType.beam,
        ),
      );
        gridLabels.add(_Label3D(_Vec3(x, maxYLine, 0), line.label, line.axisType));
    } else {
      final y = offset;
      gridSegments.add(
        _Segment(
          _Vec3(minXLine, y, 0),
          _Vec3(maxXLine, y, 0),
          model.ElementType.beam,
        ),
      );
        gridLabels.add(_Label3D(_Vec3(minXLine, y, 0), line.label, line.axisType));
    }
  }

  final centerX = (minX + maxX) / 2;
  final centerY = (minY + maxY) / 2;
  // Keep Z origin fixed on the ground plane.

  final centered = [
    for (final seg in segments)
      _Segment(
        _Vec3(seg.a.x - centerX, seg.a.y - centerY, seg.a.z),
        _Vec3(seg.b.x - centerX, seg.b.y - centerY, seg.b.z),
        seg.type,
        width: seg.width,
        height: seg.height,
        thickness: seg.thickness,
        sectionSource: seg.sectionSource,
        shapeType: seg.shapeType,
        label: seg.label,
      ),
  ];

  final centeredPoints = [
    for (final p in points) _Vec3(p.x - centerX, p.y - centerY, p.z),
  ];

  final centeredGrids = [
    for (final seg in gridSegments)
      _Segment(
        _Vec3(seg.a.x - centerX, seg.a.y - centerY, seg.a.z),
        _Vec3(seg.b.x - centerX, seg.b.y - centerY, seg.b.z),
        seg.type,
      ),
  ];

  final centeredLabels = [
    for (final l in gridLabels)
      _Label3D(
        _Vec3(l.position.x - centerX, l.position.y - centerY, l.position.z),
        l.text,
        l.axisType,
      ),
  ];

  return _Scene(
    segments: centered,
    points: centeredPoints,
    gridSegments: centeredGrids,
    gridLabels: centeredLabels,
    bounds: _Bounds(
      minX: minX - centerX,
      maxX: maxX - centerX,
      minY: minY - centerY,
      maxY: maxY - centerY,
      minZ: minZ,
      maxZ: maxZ,
    ),
  );
}

class _SceneStatus extends StatelessWidget {
  const _SceneStatus({required this.scene});

  final _Scene scene;

  @override
  Widget build(BuildContext context) {
    final steelCount = scene.segments.where((segment) => segment.sectionSource == 'aisc_v16').length;
    final circularCount = scene.segments.where((segment) => segment.shapeType == 'circular').length;
    return Card(
      color: const Color(0xFF2B3138),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          '3D: ${scene.segments.length} elements, ${scene.points.length} nodes, ${scene.gridSegments.length} grids, $steelCount steel, $circularCount circular',
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ),
    );
  }
}

enum _NavMode { orbit, pan, zoom }

class _ToolRail extends StatelessWidget {
  const _ToolRail({
    required this.compact,
    required this.mode,
    required this.onModeChanged,
    required this.onReset,
  });

  final bool compact;
  final _NavMode mode;
  final ValueChanged<_NavMode> onModeChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 38.0 : 44.0;
    return Card(
      color: const Color(0xFF2B3138),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RailButton(
              icon: Icons.pan_tool_alt,
              tooltip: 'Orbit',
              size: size,
              selected: mode == _NavMode.orbit,
              onTap: () => onModeChanged(_NavMode.orbit),
            ),
            _RailButton(
              icon: Icons.open_with,
              tooltip: 'Pan',
              size: size,
              selected: mode == _NavMode.pan,
              onTap: () => onModeChanged(_NavMode.pan),
            ),
            _RailButton(
              icon: Icons.zoom_in,
              tooltip: 'Zoom',
              size: size,
              selected: mode == _NavMode.zoom,
              onTap: () => onModeChanged(_NavMode.zoom),
            ),
            const SizedBox(height: 6),
            _RailButton(icon: Icons.refresh, tooltip: 'Reset', size: size, onTap: onReset),
          ],
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            color: selected ? Colors.white : Colors.white70,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}

class _ViewCube extends StatelessWidget {
  const _ViewCube({required this.compact, required this.onTop, required this.onFront, required this.onIso});

  final bool compact;
  final VoidCallback onTop;
  final VoidCallback onFront;
  final VoidCallback onIso;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 56.0 : 72.0;
    final fontSize = compact ? 8.0 : 10.0;
    final pad = compact ? 2.0 : 4.0;
    return Card(
      color: const Color(0xFF2B3138),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Center(
              child: Container(
                width: size * 0.55,
                height: size * 0.55,
                decoration: BoxDecoration(
                  color: const Color(0xFF39414A),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white24),
                ),
                child: const SizedBox.shrink(),
              ),
            ),
            Positioned(
              top: pad,
              left: pad,
              right: pad,
              child: TextButton(
                onPressed: onTop,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('TOP', style: TextStyle(color: Colors.white70, fontSize: fontSize)),
              ),
            ),
            Positioned(
              bottom: pad,
              left: pad,
              right: pad,
              child: TextButton(
                onPressed: onFront,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('FRONT', style: TextStyle(color: Colors.white70, fontSize: fontSize)),
              ),
            ),
            Positioned(
              left: pad,
              right: pad,
              top: size * 0.36,
              child: TextButton(
                onPressed: onIso,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('ISO', style: TextStyle(color: Colors.white70, fontSize: fontSize)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AxisGizmo extends StatelessWidget {
  const _AxisGizmo({required this.onIso});

  final VoidCallback onIso;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onIso,
      child: Card(
        color: const Color(0xFF2B3138),
        child: const Padding(
          padding: EdgeInsets.all(8),
          child: SizedBox(
            width: 48,
            height: 48,
            child: CustomPaint(painter: _AxisGizmoPainter()),
          ),
        ),
      ),
    );
  }
}

class _AxisGizmoPainter extends CustomPainter {
  const _AxisGizmoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintX = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 2;
    final paintY = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 2;
    final paintZ = Paint()
      ..color = Colors.blueAccent
      ..strokeWidth = 2;
    final endX = Offset(size.width, center.dy);
    final endZ = Offset(center.dx, 0);
    final endY = Offset(center.dx + size.width * 0.35, center.dy - size.height * 0.35);
    canvas.drawLine(center, endX, paintX);
    canvas.drawLine(center, endY, paintY);
    canvas.drawLine(center, endZ, paintZ);

    _drawLabel(canvas, endX + const Offset(-8, -10), 'X', Colors.redAccent);
    _drawLabel(canvas, endY + const Offset(2, -10), 'Y', Colors.greenAccent);
    _drawLabel(canvas, endZ + const Offset(4, -10), 'Z', Colors.blueAccent);
  }

  void _drawLabel(Canvas canvas, Offset position, String text, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ViewHint extends StatelessWidget {
  const _ViewHint({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF2B3138),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          compact ? '1 finger: orbit\n2 fingers: pan/zoom' : 'Orbit: 1 finger | Pan/Zoom: 2 fingers',
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ),
    );
  }
}
