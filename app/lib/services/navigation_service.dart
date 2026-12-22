import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/node.dart';
import '../models/edge.dart';
import '../models/building.dart';
import 'position_service.dart';

/// Route costs are step counts. Floor plan pixels have no common scale.
class NavigationService extends ChangeNotifier {
  List<Edge> currentRoute = [];
  List<Node> currentRoutePath = []; // ordered list of nodes on the path
  List<String> instructions = [];
  int currentStepIndex = 0;
  bool isNavigating = false;
  bool paused = false;
  bool awaitingConfirmation = false;
  bool stepFree = false;
  bool get tracking => isNavigating && !paused && !awaitingConfirmation;
  String get guidance {
    if (paused) {
      return 'Position uncertain. Guidance paused. Confirm a known location or end the route.';
    }
    if (awaitingConfirmation) {
      return 'Are you at ${destination?.name}? Check your surroundings before confirming.';
    }
    if (hasArrived) return 'Arrival confirmed at ${destination?.name}.';
    return getCurrentInstruction() ?? 'No active route.';
  }

  bool pause() {
    if (!isNavigating || paused) return false;
    paused = true;
    awaitingConfirmation = false;
    notifyListeners();
    return true;
  }

  void confirmArrival() {
    if (!awaitingConfirmation) return;
    awaitingConfirmation = false;
    currentNode = destination;
    currentStepIndex = currentRoute.length;
    stepsWalkedOnCurrentEdge = 0;
    isNavigating = false;
    notifyListeners();
  }

  bool resumeFrom(Node point) {
    final target = destination;
    if (!paused || target == null) return false;
    if (point.id == target.id) {
      paused = false;
      awaitingConfirmation = true;
      notifyListeners();
      return true;
    }
    if (findShortestPath(point, target, stepFree: stepFree).isEmpty) {
      return false;
    }
    startNavigation(point, target, stepFree: stepFree);
    return true;
  }

  Node? destination;
  Node? currentNode;
  int stepsWalkedOnCurrentEdge = 0;

  // All map data
  List<Node> _allNodes = [];
  final Map<int, String> floorNames = {};
  List<Edge> _allEdges = [];

  /// Load map data from a building
  void loadMap(Building building) {
    floorNames.clear();
    _allNodes = [];
    _allEdges = [];
    for (var floor in building.floors) {
      floorNames[floor.id] = floor.floorName;
      _allNodes.addAll(floor.nodes);
      _allEdges.addAll(floor.edges);
    }
    notifyListeners();
  }

  List<Node> get allNodes => _allNodes;
  List<Edge> get allEdges => _allEdges;

  /// Dijkstra search with optional step-free filtering.
  List<Edge> findShortestPath(Node start, Node end, {bool stepFree = false}) {
    // Build adjacency list (bidirectional)
    Map<int, List<Edge>> adjacency = {};
    final nodeIds = _allNodes.map((node) => node.id).toSet();
    for (var edge in _allEdges) {
      if (edge.distanceSteps <= 0 ||
          (stepFree &&
              (!edge.isAccessible || edge.direction.contains('stairs')))) {
        continue;
      }
      if (!nodeIds.contains(edge.fromNodeId) ||
          !nodeIds.contains(edge.toNodeId)) {
        continue;
      }
      adjacency.putIfAbsent(edge.fromNodeId, () => []).add(edge);
      // Add reverse edge for bidirectional navigation
      adjacency.putIfAbsent(edge.toNodeId, () => []).add(Edge(
            id: edge.id,
            fromNodeId: edge.toNodeId,
            toNodeId: edge.fromNodeId,
            distanceMeters: edge.distanceMeters,
            distanceSteps: edge.distanceSteps,
            direction: _reverseDirection(edge.direction),
            instruction: 'Walk ${edge.distanceSteps} steps',
            isAccessible: edge.isAccessible,
          ));
    }

    Map<int, double> gScore = {}; // Cost from start
    Map<int, Edge?> cameFromEdge = {};
    var openSet = <int>{start.id};
    var closedSet = <int>{};

    for (var node in _allNodes) {
      gScore[node.id] = double.infinity;
    }
    gScore[start.id] = 0;

    while (openSet.isNotEmpty) {
      // Pick node in openSet with lowest step count
      int currentId = openSet.reduce((a, b) =>
          (gScore[a] ?? double.infinity) < (gScore[b] ?? double.infinity)
              ? a
              : b);

      if (currentId == end.id) break;

      openSet.remove(currentId);
      closedSet.add(currentId);

      for (var edge in adjacency[currentId] ?? []) {
        if (closedSet.contains(edge.toNodeId)) continue;

        double tentativeG =
            (gScore[currentId] ?? double.infinity) + edge.distanceSteps;

        if (tentativeG < (gScore[edge.toNodeId] ?? double.infinity)) {
          cameFromEdge[edge.toNodeId] = edge;
          gScore[edge.toNodeId] = tentativeG;

          openSet.add(edge.toNodeId);
        }
      }
    }

    // Reconstruct path
    List<Edge> path = [];
    int? current = end.id;
    while (current != null && current != start.id) {
      Edge? edge = cameFromEdge[current];
      if (edge == null) break;
      path.insert(0, edge);
      current = edge.fromNodeId;
    }

    return path;
  }

  /// Start navigation from start node to end node
  void startNavigation(Node start, Node end, {bool stepFree = false}) {
    this.stepFree = stepFree;
    paused = false;
    awaitingConfirmation = false;
    destination = end;
    currentNode = start;
    currentRoute = findShortestPath(start, end, stepFree: stepFree);
    if (currentRoute.isEmpty) {
      stopNavigation();
      return;
    }
    stepsWalkedOnCurrentEdge = 0;

    // Build the node path and instruction list
    currentRoutePath = [start];
    instructions = [];

    for (int i = 0; i < currentRoute.length; i++) {
      Edge edge = currentRoute[i];
      Node? toNode = _findNodeById(edge.toNodeId);
      if (toNode != null) currentRoutePath.add(toNode);

      // Build human-readable instruction
      String instruction = _buildInstruction(edge, toNode, i);
      instructions.add(instruction);
    }

    currentStepIndex = 0;
    isNavigating = true;
    notifyListeners();
  }

  /// Build a human-readable instruction string
  String _buildInstruction(Edge edge, Node? toNode, int index) {
    String dirText;
    switch (edge.direction) {
      case 'left':
        dirText = 'Turn left';
        break;
      case 'right':
        dirText = 'Turn right';
        break;
      case 'slight_left':
        dirText = 'Turn slightly left';
        break;
      case 'slight_right':
        dirText = 'Turn slightly right';
        break;
      case 'up_stairs':
        dirText = 'Go up the stairs';
        break;
      case 'down_stairs':
        dirText = 'Go down the stairs';
        break;
      case 'up_elevator':
        dirText = 'Take the elevator up';
        break;
      case 'down_elevator':
        dirText = 'Take the elevator down';
        break;
      default:
        dirText = 'Walk straight';
        break;
    }

    String result;
    if (dirText == 'Walk straight') {
      result = 'Continue straight for ${edge.distanceSteps} steps';
    } else {
      result = '$dirText, then walk for ${edge.distanceSteps} steps';
    }

    if (toNode != null && toNode.nodeType != 'junction') {
      result += ' toward ${toNode.name}';
    } else if (toNode != null && toNode.nodeType == 'junction') {
      result += ' to reach the intersection';
    }
    return result;
  }

  /// Get current instruction
  String? getCurrentInstruction() {
    if (!tracking || currentStepIndex >= instructions.length) return null;
    return instructions[currentStepIndex];
  }

  /// Get next instruction preview
  String? getNextInstruction() {
    if (!tracking || currentStepIndex + 1 >= instructions.length) {
      return null;
    }
    return 'Next: ${instructions[currentStepIndex + 1]}';
  }

  /// Get the number of steps required for the current edge
  int getCurrentEdgeSteps() {
    if (currentStepIndex >= currentRoute.length) return 0;
    return currentRoute[currentStepIndex].distanceSteps;
  }

  /// Get the progress on the current edge (0.0 to 1.0)
  double getCurrentEdgeProgress() {
    int totalSteps = getCurrentEdgeSteps();
    if (totalSteps == 0) return 1.0;
    return (stepsWalkedOnCurrentEdge / totalSteps).clamp(0.0, 1.0);
  }

  /// Called every time a step is detected by SensorService
  /// Returns true if we advanced to the next edge
  bool onStepDetected() {
    if (!tracking || currentStepIndex >= currentRoute.length) return false;

    stepsWalkedOnCurrentEdge++;
    if (stepsWalkedOnCurrentEdge < getCurrentEdgeSteps()) {
      notifyListeners();
      return false;
    }
    _completeEdge();
    return true;
  }

  /// Position estimates can confirm the next waypoint but cannot skip turns.
  bool matchNextNode(int nodeId) {
    if (!tracking || currentRoute[currentStepIndex].toNodeId != nodeId) {
      return false;
    }
    _completeEdge();
    return true;
  }

  bool get canSkip => tracking && currentStepIndex + 1 < currentRoute.length;

  void advanceStep() {
    if (canSkip) _completeEdge();
  }

  void _completeEdge() {
    if (currentStepIndex == currentRoute.length - 1) {
      awaitingConfirmation = true;
      stepsWalkedOnCurrentEdge = getCurrentEdgeSteps();
      notifyListeners();
      return;
    }
    currentStepIndex++;
    stepsWalkedOnCurrentEdge = 0;
    currentNode = currentRoutePath[currentStepIndex];
    isNavigating = currentStepIndex < currentRoute.length;
    notifyListeners();
  }

  /// Check if navigation has completed
  bool get hasArrived => isNavigating == false && destination != null;

  /// Total remaining steps
  int getRemainingSteps() {
    int total = 0;
    for (int i = currentStepIndex; i < currentRoute.length; i++) {
      total += currentRoute[i].distanceSteps;
    }
    // Subtract steps already walked on current edge
    if (currentStepIndex < currentRoute.length) {
      total -= stepsWalkedOnCurrentEdge;
    }
    return total.clamp(0, 99999);
  }

  /// Get route summary
  String getRouteSummary() {
    int totalSteps =
        currentRoute.fold(0, (sum, edge) => sum + edge.distanceSteps);
    double totalMeters =
        currentRoute.fold(0.0, (sum, edge) => sum + edge.distanceMeters);
    return 'Route to ${destination?.name}: $totalSteps steps (${totalMeters.toStringAsFixed(0)} meters), ${currentRoute.length} segments';
  }

  /// Stop navigation
  void stopNavigation() {
    paused = false;
    awaitingConfirmation = false;
    isNavigating = false;
    currentRoute = [];
    currentRoutePath = [];
    instructions = [];
    currentStepIndex = 0;
    destination = null;
    currentNode = null;
    stepsWalkedOnCurrentEdge = 0;
    notifyListeners();
  }

  /// Find a node by ID
  Node? _findNodeById(int id) {
    for (var node in _allNodes) {
      if (node.id == id) return node;
    }
    return null;
  }

  /// A partial name is useful only when it identifies a single destination.
  Node? findNodeByName(String name) {
    final query = name.toLowerCase().trim();
    if (query.isEmpty) return null;
    final exact = _allNodes.where((n) => n.name.toLowerCase() == query);
    if (exact.isNotEmpty) return exact.length == 1 ? exact.single : null;
    final partial =
        _allNodes.where((n) => n.name.toLowerCase().contains(query));
    return partial.length == 1 ? partial.single : null;
  }

  /// Find a node by matching magnetic magnitude (rotation-invariant)
  /// Uses the smart magnitude value instead of raw X/Y/Z
  Node? findNodeByMagnetic(double magX, double magY, double magZ) {
    double liveMagnitude = sqrt(magX * magX + magY * magY + magZ * magZ);
    return findNodeByMagnitude(liveMagnitude);
  }

  /// Find a node by matching magnitude directly
  Node? findNodeByMagnitude(double liveMagnitude) {
    final result =
        PositionService().findClosestNode(liveMagnitude, 0, 0, _allNodes);
    return result.confidence == MatchConfidence.confident ? result.node : null;
  }

  /// Reverse a direction (for bidirectional edges)
  String _reverseDirection(String direction) {
    switch (direction) {
      case 'left':
        return 'right';
      case 'right':
        return 'left';
      case 'slight_left':
        return 'slight_right';
      case 'slight_right':
        return 'slight_left';
      case 'up_stairs':
        return 'down_stairs';
      case 'down_stairs':
        return 'up_stairs';
      case 'up_elevator':
        return 'down_elevator';
      case 'down_elevator':
        return 'up_elevator';
      default:
        return direction;
    }
  }
}
