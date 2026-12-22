import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/node.dart';
import '../models/edge.dart';
import '../models/building.dart';
import '../config/constants.dart';

/// Handles pathfinding (Dijkstra/A*) and turn-by-turn instruction generation
/// Person B owns this file
class NavigationService extends ChangeNotifier {
  List<Edge> currentRoute = [];
  List<Node> currentRoutePath = []; // ordered list of nodes on the path
  List<String> instructions = [];
  int currentStepIndex = 0;
  bool isNavigating = false;
  Node? destination;
  Node? currentNode;
  int stepsWalkedOnCurrentEdge = 0;

  // All map data
  List<Node> _allNodes = [];
  List<Edge> _allEdges = [];

  /// Load map data from a building
  void loadMap(Building building) {
    _allNodes = [];
    _allEdges = [];
    for (var floor in building.floors) {
      _allNodes.addAll(floor.nodes);
      _allEdges.addAll(floor.edges);
    }
    notifyListeners();
  }

  List<Node> get allNodes => _allNodes;
  List<Edge> get allEdges => _allEdges;

  /// A* pathfinding — finds shortest path from start to end
  List<Edge> findShortestPath(Node start, Node end) {
    // Build adjacency list (bidirectional)
    Map<int, List<Edge>> adjacency = {};
    for (var edge in _allEdges) {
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

    // A* algorithm
    Map<int, double> gScore = {}; // Cost from start
    Map<int, double> fScore = {}; // gScore + heuristic
    Map<int, Edge?> cameFromEdge = {};
    var openSet = <int>{start.id};
    var closedSet = <int>{};

    for (var node in _allNodes) {
      gScore[node.id] = double.infinity;
      fScore[node.id] = double.infinity;
    }
    gScore[start.id] = 0;
    fScore[start.id] = _heuristic(start, end);

    while (openSet.isNotEmpty) {
      // Pick node in openSet with lowest fScore
      int currentId = openSet.reduce((a, b) =>
          (fScore[a] ?? double.infinity) < (fScore[b] ?? double.infinity)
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

          Node? toNode = _findNodeById(edge.toNodeId);
          fScore[edge.toNodeId] =
              tentativeG + (toNode != null ? _heuristic(toNode, end) : 0);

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

  /// Heuristic function for A* (Euclidean distance in pixels/steps)
  double _heuristic(Node a, Node b) {
    double dx = a.xPosition - b.xPosition;
    double dy = a.yPosition - b.yPosition;
    return sqrt(dx * dx + dy * dy) / 50.0 * 1.4; // pixels → approx steps
  }

  /// Start navigation from start node to end node
  void startNavigation(Node start, Node end) {
    destination = end;
    currentNode = start;
    currentRoute = findShortestPath(start, end);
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
      result += '. You will arrive at the ${toNode.name}';
    } else if (toNode != null && toNode.nodeType == 'junction') {
      result += ' to reach the intersection';
    }
    return result;
  }

  /// Get current instruction
  String? getCurrentInstruction() {
    if (!isNavigating || currentStepIndex >= instructions.length) return null;
    return instructions[currentStepIndex];
  }

  /// Get next instruction preview
  String? getNextInstruction() {
    if (!isNavigating || currentStepIndex + 1 >= instructions.length) {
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
    if (!isNavigating || currentStepIndex >= currentRoute.length) return false;

    stepsWalkedOnCurrentEdge++;
    int needed = getCurrentEdgeSteps();

    if (stepsWalkedOnCurrentEdge >= needed) {
      // Arrived at the next node, advance to next edge
      stepsWalkedOnCurrentEdge = 0;
      currentStepIndex++;

      if (currentStepIndex < currentRoutePath.length) {
        currentNode = currentRoutePath[currentStepIndex];
      }

      if (currentStepIndex >= currentRoute.length) {
        // Reached destination
        isNavigating = false;
      }

      notifyListeners();
      return true;
    }

    notifyListeners();
    return false;
  }

  /// Manually advance to next step (skip)
  void advanceStep() {
    if (currentStepIndex < currentRoute.length - 1) {
      currentStepIndex++;
      stepsWalkedOnCurrentEdge = 0;
      if (currentStepIndex < currentRoutePath.length) {
        currentNode = currentRoutePath[currentStepIndex];
      }
      notifyListeners();
    }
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

  /// Find a node by name using multi-strategy fuzzy matching
  /// Handles: exact match, contains, reverse contains, word-by-word scoring
  Node? findNodeByName(String name) {
    String query = name.toLowerCase().trim();
    if (query.isEmpty) return null;

    // 1. Exact match
    for (var node in _allNodes) {
      if (node.name.toLowerCase() == query) return node;
    }

    // 2. Node name contains the query (e.g., query="kitchen" matches "Staff Kitchen")
    for (var node in _allNodes) {
      if (node.name.toLowerCase().contains(query)) return node;
    }

    // 3. Query contains the node name (e.g., query="go to the kitchen area" matches "Kitchen")
    for (var node in _allNodes) {
      if (query.contains(node.name.toLowerCase())) return node;
    }

    // 4. Word-by-word scoring — find the node with the most matching words
    List<String> queryWords =
        query.split(' ').where((w) => w.length > 1).toList();
    if (queryWords.isEmpty) return null;

    Node? bestMatch;
    int bestScore = 0;

    for (var node in _allNodes) {
      if (node.nodeType == 'junction') continue; // Skip junctions
      String nodeName = node.name.toLowerCase();
      int score = 0;
      for (var word in queryWords) {
        if (nodeName.contains(word)) score += 2; // Strong match
      }
      // Also check if any word in the node name appears in the query
      for (var nodeWord in nodeName.split(' ')) {
        if (nodeWord.length > 1 && query.contains(nodeWord)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        bestMatch = node;
      }
    }

    return bestMatch;
  }

  /// Find the nearest entrance node
  Node? findNearestEntrance() {
    for (var node in _allNodes) {
      if (node.nodeType == 'entrance') return node;
    }
    // Fallback: return first node
    return _allNodes.isNotEmpty ? _allNodes.first : null;
  }

  /// Find a node by matching magnetic magnitude (rotation-invariant)
  /// Uses the smart magnitude value instead of raw X/Y/Z
  Node? findNodeByMagnetic(double magX, double magY, double magZ) {
    double liveMagnitude = sqrt(magX * magX + magY * magY + magZ * magZ);
    return findNodeByMagnitude(liveMagnitude);
  }

  /// Find a node by matching magnitude directly
  Node? findNodeByMagnitude(double liveMagnitude) {
    Node? bestMatch;
    double bestDistance = double.infinity;

    for (var node in _allNodes) {
      if (!node.hasMagneticData) continue;

      // Use magnitude matching (rotation-invariant)
      double dist = (liveMagnitude - node.magMagnitude!).abs();

      // Use node's std_dev for adaptive thresholding
      // A node with low std_dev needs a tighter match
      double threshold = node.magStdDev != null
          ? max(thresholdProbable, node.magStdDev! * 3) // 3-sigma rule
          : thresholdProbable;

      if (dist < bestDistance && dist < threshold) {
        bestDistance = dist;
        bestMatch = node;
      }
    }

    return bestMatch;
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
