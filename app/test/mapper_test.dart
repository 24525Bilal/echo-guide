import 'package:echo_guide/main.dart';
import 'package:echo_guide/screens/building_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only Echo Guide QR codes can select a building', () {
    expect(parseBuildingCode('echo-guide:building:AbCd123456', scanned: true),
        'ABCD123456');
    expect(parseBuildingCode('abcd123456', scanned: true), isNull);
    expect(parseBuildingCode('abcd123456'), 'ABCD123456');
    for (final value in [
      'https://example.org',
      'echo-guide:building:12',
      'echo-guide:building:ABCDE/2345'
    ]) {
      expect(parseBuildingCode(value, scanned: true), isNull);
    }
  });

  testWidgets('manual entry works without starting the camera', (tester) async {
    String? code;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: FilledButton(
                    onPressed: () async {
                      code = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const BuildingReader()));
                    },
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find building'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter the 10'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1a2b3c4d5e');
    await tester.tap(find.text('Find building'));
    await tester.pumpAndSettle();
    expect(code, '1A2B3C4D5E');
  });

  testWidgets('mapper asks for credentials with accessible controls',
      (tester) async {
    await tester.pumpWidget(const EchoGuideApp());
    await tester.tap(find.byTooltip('Building mapper'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Buildings'), findsNothing);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your username and password.'), findsOneWidget);
    await tester.tap(find.text('Create a mapper account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
  });
}
