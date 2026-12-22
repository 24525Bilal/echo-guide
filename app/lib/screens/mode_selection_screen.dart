import 'package:flutter/material.dart';
import 'user/home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'demo_screen.dart';

import 'directory_screen.dart';
import '../models/directory.dart';

class ModeSelectionScreen extends StatelessWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final theme = Theme.of(context);
    Widget option(
            IconData icon, String title, String subtitle, Widget screen) =>
        ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Icon(icon, size: 27),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(screen));
    return Scaffold(
        body: SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                const Icon(Icons.route_rounded,
                                    color: Color(0xff00675d), size: 30),
                                const SizedBox(width: 9),
                                Expanded(
                                    child: Text('Echo Guide',
                                        style: theme.textTheme.titleLarge)),
                                IconButton(
                                    tooltip: 'Building mapper',
                                    onPressed: () =>
                                        open(const AdminHomeScreen()),
                                    icon:
                                        const Icon(Icons.domain_add_outlined)),
                              ]),
                              const SizedBox(height: 18),
                              Card(
                                  clipBehavior: Clip.antiAlias,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24)),
                                  color: const Color(0xffd9eee7),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const SizedBox(
                                            height: 118,
                                            child: CustomPaint(
                                                painter: _FloorSketch())),
                                        Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 6, 20, 20),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Text('Find a place',
                                                      style: theme.textTheme
                                                          .headlineMedium),
                                                  const SizedBox(height: 4),
                                                  const Text(
                                                      'Search every floor and see where to go on the map.'),
                                                  const SizedBox(height: 16),
                                                  FilledButton.icon(
                                                      onPressed: () async {
                                                        final venue =
                                                            await pickVenue(
                                                                context);
                                                        if (context.mounted &&
                                                            venue != null)
                                                          open(DirectoryScreen(
                                                              initial: venue));
                                                      },
                                                      icon: const Icon(
                                                          Icons.search),
                                                      label: const Text(
                                                          'Choose a building')),
                                                ])),
                                      ])),
                              const SizedBox(height: 18),
                              Card(
                                  child: Column(children: [
                                option(
                                    Icons.mic_none_rounded,
                                    'Voice navigation',
                                    'Get spoken directions',
                                    const HomeScreen()),
                                const Divider(
                                    height: 1, indent: 58, endIndent: 16),
                                option(
                                    Icons.play_circle_outline,
                                    'Try offline demo',
                                    'Practise a route step by step',
                                    const DemoScreen()),
                              ])),
                              const SizedBox(height: 26),
                              Text('Sample maps',
                                  style: theme.textTheme.titleLarge),
                              const SizedBox(height: 12),
                              for (final venue in examples)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: CircleAvatar(
                                        backgroundColor:
                                            theme.colorScheme.primaryContainer,
                                        child: Icon(venue == examples.first
                                            ? Icons.local_hospital_outlined
                                            : Icons.storefront_outlined)),
                                    title: Text(venue.name),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () =>
                                        open(DirectoryScreen(initial: venue))),
                            ]))))));
  }
}

class _FloorSketch extends CustomPainter {
  const _FloorSketch();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, 7);
    canvas.rotate(-.08);
    final brush = Paint();
    for (final r in const [
      Rect.fromLTWH(-300, -10, 190, 65),
      Rect.fromLTWH(-97, -10, 60, 65),
      Rect.fromLTWH(-300, 70, 255, 34),
      Rect.fromLTWH(-30, 70, 61, 34),
      Rect.fromLTWH(-22, -10, 53, 42),
      Rect.fromLTWH(46, -10, 85, 42),
      Rect.fromLTWH(46, 70, 254, 34),
      Rect.fromLTWH(146, -10, 154, 65),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)),
          brush..color = const Color(0xffb6dbd0));
    }
    final path = Path()
      ..moveTo(-122, 85)
      ..lineTo(-122, 62)
      ..lineTo(-29, 62)
      ..lineTo(-29, 51)
      ..lineTo(89, 51);
    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xff00675d)
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke);
    canvas.drawCircle(const Offset(-122, 85), 10, brush..color = Colors.white);
    canvas.drawCircle(
        const Offset(-122, 85), 7, brush..color = const Color(0xff00675d));
    canvas.translate(89, 51);
    canvas.rotate(.08);
    final pin = Path()
      ..moveTo(0, 0)
      ..cubicTo(-4, -5, -18, -17, -18, -27)
      ..arcToPoint(const Offset(18, -27), radius: const Radius.circular(18))
      ..cubicTo(18, -17, 4, -5, 0, 0);
    canvas.drawPath(pin, brush..color = const Color(0xffce4c21));
    canvas.drawCircle(const Offset(0, -27), 7, brush..color = Colors.white);
  }

  @override
  bool shouldRepaint(_FloorSketch oldDelegate) => false;
}
