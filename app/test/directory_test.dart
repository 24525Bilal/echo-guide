import 'package:echo_guide/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('search finds a department by keyword on another floor',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    final hospital = find.text('Cedar Hospital');
    await tester.ensureVisible(hospital);
    await tester.tap(hospital);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'HEART');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cardiology'));
    await tester.pumpAndSettle();
    final label = find.text('First floor · Pin 1');
    await tester.scrollUntilVisible(label, 180,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(label, findsOneWidget);
    final clear = find.byTooltip('Clear selection');
    await Scrollable.ensureVisible(tester.element(clear), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(find.text('First floor · Pin 1'), findsNothing);
  });
  testWidgets('a floor qualifier narrows the results before submitting',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    final hospital = find.text('Cedar Hospital');
    await tester.ensureVisible(hospital);
    await tester.tap(hospital);
    await tester.pumpAndSettle();
    final input = find.byType(TextField);
    await tester.enterText(input, 'elevator');
    await tester.pumpAndSettle();
    expect(find.text('2 results'), findsOneWidget);
    await tester.enterText(input, 'first elevator');
    await tester.pumpAndSettle();
    expect(find.text('1 result'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('First floor · Pin 6'), 180,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('First floor · Pin 6'), findsOneWidget);
  });

  testWidgets('store visitors can recover from an empty search',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    final store = find.text('Market Hall');
    await tester.ensureVisible(store);
    await tester.tap(store);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pumpAndSettle();
    expect(find.textContaining('No matching'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'phones');
    await tester.pumpAndSettle();
    expect(find.text('Electronics'), findsOneWidget);
  });
}
