import 'package:echo_guide/models/directory.dart';
import 'package:echo_guide/screens/directory_screen.dart';
import 'package:echo_guide/screens/plan_path_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final line = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is PlanPathPainter);
  Future<void> select(WidgetTester tester, Venue venue, String query) async {
    await tester.pumpWidget(MaterialApp(home: DirectoryScreen(initial: venue)));
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  testWidgets('path starts on the destination floor and can be hidden',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await select(tester, examples.first, 'heart');
    expect(find.text('Path from Lifts'), findsOneWidget);
    expect(line, findsOneWidget);
    final path = tester.widget<CustomPaint>(line).painter as PlanPathPainter;
    expect(path.points.first, const Offset(.775, .82));
    expect(path.destination, const Offset(.225, .19));
    await tester.tap(find.text('Path from Lifts'));
    await tester.pumpAndSettle();
    expect(line, findsNothing);
    await tester.tap(find.text('Ground floor'));
    await tester.pumpAndSettle();
    expect(find.text('Path from Lifts'), findsNothing);
    expect(line, findsNothing);
  });

  testWidgets('pins without mapped paths have no line or toggle',
      (tester) async {
    await select(tester, examples.last, 'Entrance');
    expect(line, findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
  });
}
