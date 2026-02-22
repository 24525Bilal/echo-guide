import 'package:flutter/foundation.dart';
import '../models/building.dart';
import '../models/node.dart';
import '../models/edge.dart';
import 'api_service.dart';

/// Manages map data — download, cache, and provide access to building maps
/// Person B owns this file
class MapService extends ChangeNotifier {
  Building? currentBuilding;
  List<Node> currentNodes = [];
  List<Edge> currentEdges = [];
  int currentFloor = 0;
  bool isLoading = false;

  final ApiService _api = ApiService();

  /// Download and set the current building map
  Future<void> loadBuilding(int buildingId) async {
    isLoading = true;
    notifyListeners();

    try {
      currentBuilding = await _api.downloadMap(buildingId);
      if (currentBuilding!.floors.isNotEmpty) {
        _setFloor(0);
      }
    } catch (e) {
      debugPrint('Error loading building: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  /// Switch to a different floor
  void _setFloor(int floorNumber) {
    currentFloor = floorNumber;
    final floor = currentBuilding?.floors.firstWhere(
      (f) => f.floorNumber == floorNumber,
      orElse: () => currentBuilding!.floors.first,
    );
    currentNodes = floor?.nodes ?? [];
    currentEdges = floor?.edges ?? [];
    notifyListeners();
  }

  /// Get all nodes on current floor
  List<Node> getNodesOnFloor(int floor) {
    return currentBuilding?.floors
            .firstWhere((f) => f.floorNumber == floor,
                orElse: () => currentBuilding!.floors.first)
            .nodes ??
        [];
  }

  /// Find node by name
  Node? findNode(String name) {
    String lower = name.toLowerCase();
    for (var floor in currentBuilding?.floors ?? []) {
      for (var node in floor.nodes) {
        if (node.name.toLowerCase().contains(lower)) {
          return node;
        }
      }
    }
    return null;
  }

  /// Get all location names (for voice search)
  List<String> getAllLocationNames() {
    List<String> names = [];
    for (var floor in currentBuilding?.floors ?? []) {
      for (var node in floor.nodes) {
        if (node.nodeType != 'junction') {
          names.add(node.name);
        }
      }
    }
    return names;
  }
}
