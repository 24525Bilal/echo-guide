import 'package:flutter/material.dart';
import 'user/home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'demo_screen.dart';

class ModeSelectionScreen extends StatelessWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget option(IconData icon, String title, String detail, Widget page,
        {bool featured = false}) {
      final ink = featured ? const Color(0xff062923) : Colors.white;
      return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
              color:
                  featured ? const Color(0xff88f3ce) : const Color(0xff192b35),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => page)),
                child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 19, horizontal: 17),
                    child: Row(children: [
                      Icon(icon,
                          size: 30,
                          color: featured ? ink : const Color(0xff88f3ce)),
                      const SizedBox(width: 16),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(title,
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 21,
                                    color: ink)),
                            const SizedBox(height: 4),
                            Text(detail,
                                style: TextStyle(
                                    fontSize: 15,
                                    height: 1.35,
                                    color: featured
                                        ? ink
                                        : const Color(0xffc0d3dd))),
                          ])),
                      Icon(Icons.chevron_right, color: ink),
                    ])),
              )));
    }

    return Scaffold(
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 26),
                        children: [
                          Row(children: [
                            const Icon(Icons.graphic_eq_rounded,
                                color: Color(0xff88f3ce), size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Semantics(
                                    header: true,
                                    child: const Text('Echo Guide',
                                        style: TextStyle(
                                            fontSize: 31,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: -1))))
                          ]),
                          const SizedBox(height: 22),
                          const ExcludeSemantics(
                              child: SizedBox(
                                  height: 134,
                                  child: CustomPaint(painter: _RouteSketch()))),
                          const SizedBox(height: 26),
                          option(
                              Icons.route_outlined,
                              'Try offline demo',
                              'Practice a route while seated.',
                              const DemoScreen(),
                              featured: true),
                          option(
                              Icons.mic_none_rounded,
                              'Voice navigation',
                              'Choose a mapped destination.',
                              const HomeScreen()),
                          option(
                              Icons.map_outlined,
                              'Building mapper',
                              'Add floors, places and paths.',
                              const AdminHomeScreen()),
                          const SizedBox(height: 8),
                          const Text(
                              'Experimental guidance. Echo Guide cannot detect obstacles. Do not use it for independent travel.',
                              style: TextStyle(
                                  color: Color(0xffc0d3dd),
                                  height: 1.45,
                                  fontSize: 15)),
                        ])))));
  }
}

class _RouteSketch extends CustomPainter {
  const _RouteSketch();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final box =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    canvas.clipRRect(box);
    canvas.drawRRect(box, Paint()..color = const Color(0xff162934));
    final wall = Paint()
      ..color = const Color(0xff324b58)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (final x in [0.18, 0.38, 0.65, 0.9]) {
      canvas.drawLine(Offset(w * x, 0), Offset(w * x, 32), wall);
      canvas.drawLine(Offset(w * x, 104), Offset(w * x, 134), wall);
    }
    canvas.drawPath(
        Path()
          ..moveTo(0, 32)
          ..lineTo(w * .38, 32)
          ..lineTo(w * .38, 68)
          ..lineTo(0, 68)
          ..moveTo(w * .53, 0)
          ..lineTo(w * .53, 32)
          ..lineTo(w, 32)
          ..moveTo(w * .53, 134)
          ..lineTo(w * .53, 76)
          ..lineTo(w, 76)
          ..moveTo(0, 104)
          ..lineTo(w * .38, 104),
        wall);
    final start = Offset(.11 * w, 86), end = Offset(.84 * w, 54);
    final route = Paint()
      ..color = const Color(0xff88f3ce)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 5;
    canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(.455 * w, 86)
          ..lineTo(.455 * w, 54)
          ..lineTo(end.dx, 54),
        route);
    canvas.drawCircle(start, 10, Paint()..color = Colors.white);
    canvas.drawCircle(start, 5, Paint()..color = const Color(0xff162934));
    canvas.drawCircle(end, 24, Paint()..color = const Color(0x40ffbb75));
    canvas.drawCircle(end, 12, Paint()..color = const Color(0xffffbb75));
    canvas.drawCircle(end, 5, Paint()..color = const Color(0xff162934));
  }

  @override
  bool shouldRepaint(_RouteSketch oldDelegate) => false;
}
