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
    expect(nav.awaitingConfirmation, isTrue);
    expect(nav.hasArrived, isFalse);
    expect(nav.onStepDetected(), isFalse);
    nav.confirmArrival();
    expect(nav.hasArrived, isTrue);
    expect(nav.currentNode, b);
    expect(nav.getCurrentInstruction(), isNull);
    expect(nav.getRemainingSteps(), 0);
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.onStepDetected(), isFalse);
    expect(updates, 2);
  });

  test('early destination and duplicate observations cannot skip turns', () {
    expect(nav.matchNextNode(c.id), isFalse);
    expect(nav.matchNextNode(b.id), isTrue);
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.matchNextNode(c.id), isTrue);
    expect(nav.awaitingConfirmation, isTrue);
    expect(nav.hasArrived, isFalse);
    expect(nav.onStepDetected(), isFalse);
    nav.confirmArrival();
    expect(nav.hasArrived, isTrue);
  });

  test('steps and position matches share progress', () {
    expect(nav.onStepDetected(), isFalse);
    expect(nav.getRemainingSteps(), 3);
    nav.matchNextNode(b.id);
    expect(nav.getRemainingSteps(), 2);
    expect(nav.onStepDetected(), isFalse);
    expect(nav.onStepDetected(), isTrue);
    expect(nav.awaitingConfirmation, isTrue);
    expect(nav.hasArrived, isFalse);
    expect(nav.onStepDetected(), isFalse);
    nav.confirmArrival();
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

  test('loss freezes progress until a known waypoint is chosen', () {
    expect(nav.pause(), isTrue);
    expect(nav.pause(), isFalse);
    expect(nav.onStepDetected(), isFalse);
    expect(nav.matchNextNode(b.id), isFalse);
    expect(nav.resumeFrom(isolated), isFalse);
    expect(nav.paused, isTrue);
    expect(nav.resumeFrom(b), isTrue);
    expect(nav.getRemainingSteps(), 2);
    nav.matchNextNode(c.id);
    nav.pause();
    nav.confirmArrival();
    expect(nav.hasArrived, isFalse);
    expect(nav.resumeFrom(a), isTrue);
    expect(nav.getRemainingSteps(), 4);
  });

  test('step-free routes avoid shortcuts and never fall back to stairs', () {
    for (final direction in ['up_stairs', 'down_stairs', 'straight']) {
      final shortcut = Edge(
          id: 9,
          fromNodeId: 1,
          toNodeId: 3,
          distanceMeters: 1,
          distanceSteps: 1,
          direction: direction,
          instruction: 'Shortcut',
          isAccessible: direction != 'straight');
      nav.loadMap(Building(id: 1, name: 'Test', floors: [
        Floor(
            id: 1,
            floorNumber: 0,
            floorName: 'Ground',
            nodes: [a, b, c],
            edges: [link(1, 2), link(2, 3), shortcut])
      ]));
      expect(nav.findShortestPath(a, c), hasLength(1));
      expect(nav.findShortestPath(a, c, stepFree: true), hasLength(2));
      expect(nav.findShortestPath(c, a, stepFree: true), hasLength(2));
      nav.loadMap(Building(id: 1, name: 'Test', floors: [
        Floor(
            id: 1,
            floorNumber: 0,
            floorName: 'Ground',
            nodes: [a, c],
            edges: [shortcut])
      ]));
      nav.startNavigation(c, a, stepFree: true);
      expect(nav.isNavigating, isFalse);
    }
  });

  test('ambiguous fingerprints cannot select the first node', () {
    Node sample(int id, double mag) => Node(
        id: id,
        name: 'Sample',
        floorId: 1,
        nodeType: 'room',
        xPosition: 0,
        yPosition: 0,
        magMagnitude: mag);
    final x = sample(1, 42), y = sample(2, 42.1);
    for (final points in [
      [x, y],
      [y, x],
      [x]
    ]) {
      nav.loadMap(Building(id: 1, name: 'Test', floors: [
        Floor(id: 1, floorNumber: 0, floorName: 'Ground', nodes: points)
      ]));
      expect(nav.findNodeByMagnitude(42), points.length == 1 ? x : null);
      expect(nav.findNodeByMagnitude(double.nan), isNull);
      expect(nav.findNodeByMagnitude(0), isNull);
    }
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
