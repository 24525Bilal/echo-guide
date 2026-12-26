import 'package:echo_guide/models/directory.dart';
import 'package:echo_guide/screens/admin/plan_path_editor.dart';
import 'package:echo_guide/screens/directory_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final floor = examples.first.floors.first;
  Place? result;

  Future<void> open(WidgetTester tester, Place destination) async {
    result = null;
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () async {
                        result = await Navigator.push<Place>(
                            context,
                            MaterialPageRoute(
                                builder: (_) => PlanPathEditor(
                                    floor: floor, destination: destination)));
                      },
                      child: const Text('Open')),
                ))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('trace, undo and apply a path to a destination', (tester) async {
    final pin = floor.places.first.withPath(null);
    await open(tester, pin);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.enterText(find.byType(TextField), ' Entrance ');
    final box = tester.getRect(find.byType(PlanView));
    for (final y in [.94, .19, .3]) {
      await tester.tapAt(box.topLeft + Offset(box.width * .5, box.height * y));
      await tester.pumpAndSettle();
    }
    expect(find.text('3 of 100 points'), findsOneWidget);
    await tester.tap(find.text('Undo point'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply path'));
    await tester.pumpAndSettle();
    expect(result!.name, pin.name);
    expect(result!.path!.origin, 'Entrance');
    expect(result!.path!.points, hasLength(2));
    expect(result!.path!.points.last.dy, closeTo(.19, .001));
    expect(pin.path, isNull);
  });

  testWidgets('start over and back leave the saved path untouched',
      (tester) async {
    final pin = floor.places.first;
    await open(tester, pin);
    await tester.tap(find.text('Start over'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the starting point.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(pin.path!.points, hasLength(2));
  });

  testWidgets('remove a path without deleting the destination', (tester) async {
    final pin = floor.places.first;
    await open(tester, pin);
    await tester.tap(find.text('Remove path'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(result!.toJson(), pin.withPath(null).toJson());
  });
}
