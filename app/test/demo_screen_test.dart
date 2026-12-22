import 'package:echo_guide/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('screen reader controls have names and usable touch targets',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tester.tap(find.text('Try offline demo'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets(
      'offline demo runs from the start screen through arrival and restart',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    await tester.tap(find.text('Try offline demo'));
    await tester.pumpAndSettle();
    expect(find.text('Current stop · Main Entrance'), findsOneWidget);
    await tester.tap(find.text('Simulate one step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate waypoint'));
    await tester.pumpAndSettle();
    expect(find.text('Current stop · Ground Lobby'), findsOneWidget);
    await tester.tap(find.text('Simulate waypoint'));
    await tester.pumpAndSettle();
    expect(find.text('Demo complete'), findsNothing);
    await tester.tap(find.text('Confirm arrival'));
    await tester.pumpAndSettle();
    expect(find.text('Demo complete'), findsOneWidget);
    expect(find.text('0 simulated steps remaining'), findsOneWidget);
    await tester.tap(find.text('Restart demo'));
    await tester.pumpAndSettle();
    expect(find.text('Current stop · Main Entrance'), findsOneWidget);
  });
  testWidgets('large text keeps demo controls reachable', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const EchoGuideApp());
    for (final label in [
      'Try offline demo',
      'Simulate signal loss',
      'Resume from Main Entrance',
      'Simulate waypoint'
    ]) {
      final control = find.text(label);
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Current stop · Ground Lobby'), findsOneWidget);
  });

  testWidgets('the upstairs route explains missing step-free access',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    await tester.tap(find.text('Try offline demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Reception ·').first);
    await tester.pumpAndSettle();
    final room = find.textContaining('Room 301 ·').last;
    await tester.ensureVisible(room);
    await tester.tap(room);
    await tester.pumpAndSettle();
    expect(find.text('Main Staircase'), findsOneWidget);
    await tester.tap(find.text('Step-free route'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No step-free route'), findsOneWidget);
    expect(find.text('Simulate waypoint'), findsNothing);
  });
}
