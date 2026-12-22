import 'package:echo_guide/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    expect(find.text('Demo complete'), findsOneWidget);
    expect(find.text('0 simulated steps remaining'), findsOneWidget);
    await tester.tap(find.text('Restart demo'));
    await tester.pumpAndSettle();
    expect(find.text('Current stop · Main Entrance'), findsOneWidget);
  });
}
