import 'package:flutter/material.dart';

/// Draw in the plan's coordinate space so the line pans and scales with the pins.
class PlanPathPainter extends CustomPainter {
  final List<Offset> points;
  final Offset destination;
  final bool editing;

  const PlanPathPainter(this.points, this.destination, {required this.editing});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    Offset scale(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final line = Path()
      ..addPolygon([...points.map(scale), scale(destination)], false);
    final pen = Paint()
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const color = Color(0xff164fbb);
    canvas.drawPath(
        line,
        pen
          ..strokeWidth = 8
          ..color = Colors.white);
    canvas.drawPath(
        line,
        pen
          ..strokeWidth = 4
          ..color = color);
    pen.style = PaintingStyle.fill;
    for (final point in editing ? points : points.take(1)) {
      final radius = point == points.first ? 8.0 : 4.0;
      canvas.drawCircle(scale(point), radius + 2, pen..color = Colors.white);
      canvas.drawCircle(scale(point), radius, pen..color = color);
    }
  }

  @override
  bool shouldRepaint(PlanPathPainter old) =>
      old.points != points ||
      old.destination != destination ||
      old.editing != editing;
}
