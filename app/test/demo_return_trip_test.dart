import 'dart:convert';

import 'package:echo_guide/models/building.dart';
import 'package:echo_guide/services/navigation_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('demo route from Reception to Main Entrance takes 25 steps', () async {
    final data = await rootBundle.loadString('assets/demo.json');
    final nav = NavigationService();
    addTearDown(nav.dispose);
    nav.loadMap(Building.fromJson(jsonDecode(data)));

    final reception = nav.allNodes.singleWhere((n) => n.name == 'Reception');
    final entrance = nav.allNodes.singleWhere((n) => n.name == 'Main Entrance');
    nav.startNavigation(reception, entrance);

    expect(
      nav.currentRoutePath.map((node) => node.name),
      ['Reception', 'Ground Lobby', 'Main Entrance'],
    );
    expect(nav.getRemainingSteps(), 25);
  });
}
