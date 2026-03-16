import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Canvas3DPreview extends ConsumerStatefulWidget {
  const Canvas3DPreview({super.key});

  @override
  ConsumerState<Canvas3DPreview> createState() => _Canvas3DPreviewState();
}

class _Canvas3DPreviewState extends ConsumerState<Canvas3DPreview> {
  double _rotX = -0.6;
  double _rotY = 0.6;
  double _scale = 1.0;

  void _onPan(DragUpdateDetails details) {
    setState(() {
      _rotY += details.delta.dx * 0.01;
      _rotX += details.delta.dy * 0.01;
    });
  }

  void _onScale(ScaleUpdateDetails details) {
    setState(() {
      _scale = (_scale * details.scale).clamp(0.5, 2.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: _onPan,
      onScaleUpdate: _onScale,
      child: CustomPaint(
        size: const Size(2000, 2000),
        painter: _Preview3DPainter(rotX: _rotX, rotY: _rotY, scale: _scale),
      ),
    );
  }
}

class _Preview3DPainter extends CustomPainter {
  _Preview3DPainter({required this.rotX, required this.rotY, required this.scale});

  final double rotX;
  final double rotY;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale, scale);

    final axisPaint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 2;

    final gridPaint = Paint()
      ..color = Colors.black26
      ..strokeWidth = 1;

    // Draw axes (X,Y,Z)
    _drawLine3D(canvas, axisPaint, const _Vec3(0, 0, 0), const _Vec3(300, 0, 0), rotX, rotY, Colors.red);
    _drawLine3D(canvas, axisPaint, const _Vec3(0, 0, 0), const _Vec3(0, 300, 0), rotX, rotY, Colors.green);
    _drawLine3D(canvas, axisPaint, const _Vec3(0, 0, 0), const _Vec3(0, 0, 300), rotX, rotY, Colors.blue);

    // Ground grid
    for (int i = -5; i <= 5; i++) {
      _drawLine3D(canvas, gridPaint, _Vec3(i * 50.0, -250, 0), _Vec3(i * 50.0, 250, 0), rotX, rotY);
      _drawLine3D(canvas, gridPaint, _Vec3(-250, i * 50.0, 0), _Vec3(250, i * 50.0, 0), rotX, rotY);
    }

    // Simple box as placeholder structure
    final boxPaint = Paint()
      ..color = Colors.blueGrey
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final p0 = const _Vec3(-120, -80, 0);
    final p1 = const _Vec3(120, -80, 0);
    final p2 = const _Vec3(120, 80, 0);
    final p3 = const _Vec3(-120, 80, 0);
    final p4 = const _Vec3(-120, -80, 120);
    final p5 = const _Vec3(120, -80, 120);
    final p6 = const _Vec3(120, 80, 120);
    final p7 = const _Vec3(-120, 80, 120);

    _drawLine3D(canvas, boxPaint, p0, p1, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p1, p2, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p2, p3, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p3, p0, rotX, rotY);

    _drawLine3D(canvas, boxPaint, p4, p5, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p5, p6, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p6, p7, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p7, p4, rotX, rotY);

    _drawLine3D(canvas, boxPaint, p0, p4, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p1, p5, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p2, p6, rotX, rotY);
    _drawLine3D(canvas, boxPaint, p3, p7, rotX, rotY);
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
    // Rotate around X and Y
    final cosX = math.cos(rx);
    final sinX = math.sin(rx);
    final cosY = math.cos(ry);
    final sinY = math.sin(ry);

    double y = v.y * cosX - v.z * sinX;
    double z = v.y * sinX + v.z * cosX;
    double x = v.x * cosY + z * sinY;
    z = -v.x * sinY + z * cosY;

    // Simple perspective
    const double dist = 800;
    final scale = dist / (dist + z);
    return Offset(x * scale, y * scale);
  }

  @override
  bool shouldRepaint(covariant _Preview3DPainter oldDelegate) {
    return rotX != oldDelegate.rotX || rotY != oldDelegate.rotY || scale != oldDelegate.scale;
  }
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}
