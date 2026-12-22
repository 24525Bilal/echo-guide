import 'package:echo_guide/models/building.dart';
import 'package:echo_guide/models/edge.dart';
import 'package:echo_guide/models/node.dart';
import 'package:echo_guide/services/navigation_service.dart';
import 'package:echo_guide/services/sensor_fusion_service.dart';
import 'package:flutter_test/flutter_test.dart';

Node point(int id) => Node(
    id: id,
    floorId: 1,
    name: 'Point $id',
    nodeType: 'junction',
    xPosition: id.toDouble(),
    yPosition: 0);
Edge link(int a, int b) => Edge(
    id: a,
    fromNodeId: a,
    toNodeId: b,
    distanceMeters: 1.4,
    distanceSteps: 2,
    direction: 'straight',
    instruction: 'Walk two steps');

void main() {
  late NavigationService nav;
  final a = point(1), b = point(2), c = point(3), isolated = point(4);
  setUp(() {
    nav = NavigationService()
      ..loadMap(Building(id: 1, name: 'Demo', floors: [
        Floor(
            id: 1,
            floorNumber: 0,
            floorName: 'Ground',
            nodes: [a, b, c, isolated],
            edges: [link(1, 2), link(2, 3), link(3, 99), link(99, 4)])
      ]));
    nav.startNavigation(a, c);
  });
  tearDown(() => nav.dispose());

  test('final position match completes exactly once', () {
    nav.startNavigation(a, b);
    var updates = 0;
    nav.addListener(() => updates++);
    expect(nav.matchNextNode(b.id), isTrue);
    expect(nav.hasArrived, isTrue);
    expect(nav.currentNode, b);
    expect(nav.getCurrentInstruction(), isNull);
    expect(nav.getRemainingSteps(), 0);
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.onStepDetected(), isFalse);
    expect(updates, 1);
  });

  test('early destination and duplicate observations cannot skip turns', () {
    expect(nav.matchNextNode(c.id), isFalse);
    expect(nav.matchNextNode(b.id), isTrue);
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.matchNextNode(c.id), isTrue);
    expect(nav.hasArrived, isTrue);
  });

  test('steps and position matches share progress', () {
    expect(nav.onStepDetected(), isFalse);
    expect(nav.getRemainingSteps(), 3);
    nav.matchNextNode(b.id);
    expect(nav.getRemainingSteps(), 2);
    expect(nav.onStepDetected(), isFalse);
    expect(nav.onStepDetected(), isTrue);
    expect(nav.hasArrived, isTrue);
  });

  test('manual skip cannot announce arrival', () {
    nav.advanceStep();
    expect(nav.canSkip, isFalse);
    nav.advanceStep();
    expect(nav.currentNode, b);
    expect(nav.isNavigating, isTrue);
    expect(nav.hasArrived, isFalse);
  });

  test('invalid links cannot connect an isolated node', () {
    nav.startNavigation(a, isolated);
    expect(nav.isNavigating, isFalse);
    expect(nav.hasArrived, isFalse);
    expect(nav.currentRoute, isEmpty);
  });

  test('cancelled routes ignore subsequent sensor events', () {
    nav.stopNavigation();
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.onStepDetected(), isFalse);
    expect(nav.hasArrived, isFalse);
  });

  test('losing a magnetic match clears the previous estimate', () {
    final fusion = SensorFusionService();
    addTearDown(fusion.dispose);
    fusion.updateMagnetic(b, 0.9);
    expect(fusion.bestEstimateNode, b);
    fusion.updateMagnetic(null, 0);
    expect(fusion.bestEstimateNode, isNull);
  });
}
