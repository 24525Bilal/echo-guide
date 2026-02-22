import 'package:flutter/foundation.dart';
import 'dart:collection';
import '../models/node.dart';
import '../models/edge.dart';

/// Handles pathfinding (Dijkstra) and turn-by-turn voice instruction generation
/// Person B owns this file
class NavigationService extends ChangeNotifier {
  List<Edge> currentRoute = [];
  List<String> instructions = [];
  int currentStepIndex = 0;
  bool isNavigating = false;
  Node? destination;

  /// Find shortest path from start to end using Dijkstra's algorithm
  List<Edge> findShortestPath(
      Node start, Node end, List<Node> nodes, List<Edge> edges) {
    // Build adjacency list (both directions)
    Map<int, List<Edge>> adjacency = {};
    for (var edge in edges) {
      adjacency.putIfAbsent(edge.fromNodeId, () => []).add(edge);
      // Add reverse edge
      adjacency.putIfAbsent(edge.toNodeId, () => []).add(Edge(
            id: edge.id,
            fromNodeId: edge.toNodeId,
            toNodeId: edge.fromNodeId,
            distanceMeters: edge.distanceMeters,
            distanceSteps: edge.distanceSteps,
            direction: _reverseDirection(edge.direction),
            instruction: 'Walk ${edge.distanceSteps} steps',
          ));
    }

    // Dijkstra's algorithm
    Map<int, double> distances = {};
    Map<int, Edge?> previousEdge = {};
    var visited = <int>{};

    for (var node in nodes) {
      distances[node.id] = double.infinity;
    }
    distances[start.id] = 0;

    while (true) {
      // Find unvisited node with smallest distance
      int? currentId;
      double minDist = double.infinity;
      for (var entry in distances.entries) {
        if (!visited.contains(entry.key) && entry.value < minDist) {
          minDist = entry.value;
          currentId = entry.key;
        }
      }

      if (currentId == null || currentId == end.id) break;
      visited.add(currentId);

      // Update neighbors
      for (var edge in adjacency[currentId] ?? []) {
        if (visited.contains(edge.toNodeId)) continue;

        double newDist = distances[currentId]! + edge.distanceSteps;
        if (newDist < (distances[edge.toNodeId] ?? double.infinity)) {
          distances[edge.toNodeId] = newDist;
          previousEdge[edge.toNodeId] = edge;
        }
      }
    }

    // Reconstruct path
    List<Edge> path = [];
    int? current = end.id;
    while (current != null && current != start.id) {
      Edge? edge = previousEdge[current];
      if (edge == null) break;
      path.insert(0, edge);
      current = edge.fromNodeId;
    }

    return path;
  }

  /// Start navigation from start to end
  void startNavigation(
      Node start, Node end, List<Node> nodes, List<Edge> edges) {
    destination = end;
    currentRoute = findShortestPath(start, end, nodes, edges);
    instructions = currentRoute.map((e) => e.instruction).toList();
    currentStepIndex = 0;
    isNavigating = true;
    notifyListeners();
  }

  /// Get current instruction
  String? getCurrentInstruction() {
    if (!isNavigating || currentStepIndex >= instructions.length) return null;
    return instructions[currentStepIndex];
  }

  /// Get next instruction preview
  String? getNextInstruction() {
    if (!isNavigating || currentStepIndex + 1 >= instructions.length)
      return null;
    return 'Next: ${instructions[currentStepIndex + 1]}';
  }

  /// Move to next instruction
  void advanceStep() {
    if (currentStepIndex < instructions.length - 1) {
      currentStepIndex++;
      notifyListeners();
    }
  }

  /// Get total remaining steps
  int getRemainingSteps() {
    int total = 0;
    for (int i = currentStepIndex; i < currentRoute.length; i++) {
      total += currentRoute[i].distanceSteps;
    }
    return total;
  }

  /// Get route summary
  String getRouteSummary() {
    int totalSteps =
        currentRoute.fold(0, (sum, edge) => sum + edge.distanceSteps);
    return 'Route to ${destination?.name}: $totalSteps steps, ${currentRoute.length} turns';
  }

  /// Stop navigation
  void stopNavigation() {
    isNavigating = false;
    currentRoute = [];
    instructions = [];
    currentStepIndex = 0;
    destination = null;
    notifyListeners();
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
        return direction; // straight stays straight
    }
  }

  /// Find a node by name (for voice search)
  Node? findNodeByName(String name, List<Node> nodes) {
    String nameLower = name.toLowerCase();
    for (var node in nodes) {
      if (node.name.toLowerCase().contains(nameLower)) {
        return node;
      }
    }
    return null;
  }
}
