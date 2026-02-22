import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/node.dart';
import '../models/edge.dart';
import '../config/constants.dart';

/// Handles magnetic fingerprint matching and dead reckoning position tracking
/// Person B owns this file
class PositionService extends ChangeNotifier {
  Node? currentNode;
  MatchConfidence currentConfidence = MatchConfidence.none;
  int currentFloor = 0;

  // Position estimator (dead reckoning)
  double estimatedX = 0;
  double estimatedY = 0;

  // Floor detection
  double? _referencePressure;
  int _referenceFloor = 0;

  /// Find the closest matching node based on magnetic fingerprint
  MatchResult findClosestNode(
      double magX, double magY, double magZ, List<Node> nodes) {
    double bestDistance = double.infinity;
    Node? bestNode;

    for (final node in nodes) {
      if (!node.hasMagneticData) continue;

      double distance = _euclideanDistance(
        magX,
        magY,
        magZ,
        node.magX!,
        node.magY!,
        node.magZ!,
      );

      if (distance < bestDistance) {
        bestDistance = distance;
        bestNode = node;
      }
    }

    if (bestNode == null) {
      return MatchResult(
          node: null, confidence: MatchConfidence.none, distance: 0);
    }

    MatchConfidence confidence;
    if (bestDistance < THRESHOLD_CONFIDENT) {
      confidence = MatchConfidence.confident;
    } else if (bestDistance < THRESHOLD_PROBABLE) {
      confidence = MatchConfidence.probable;
    } else {
      confidence = MatchConfidence.none;
    }

    return MatchResult(
        node: bestNode, confidence: confidence, distance: bestDistance);
  }

  /// Update position using magnetic matching + dead reckoning
  void updatePosition({
    required double magX,
    required double magY,
    required double magZ,
    required double compassHeading,
    required bool stepDetected,
    required List<Node> nodes,
  }) {
    // 1. Try magnetic matching
    var match = findClosestNode(magX, magY, magZ, nodes);

    if (match.confidence == MatchConfidence.confident) {
      // Strong match → snap to this node
      currentNode = match.node;
      currentConfidence = match.confidence;
      estimatedX = match.node!.xPosition;
      estimatedY = match.node!.yPosition;
    } else if (stepDetected) {
      // 2. Dead reckoning — update position based on step + heading
      double headingRad = compassHeading * pi / 180;
      estimatedX += DEFAULT_STEP_LENGTH * sin(headingRad);
      estimatedY += DEFAULT_STEP_LENGTH * cos(headingRad);
    }

    // 3. Update probable match
    if (match.confidence == MatchConfidence.probable) {
      currentNode = match.node;
      currentConfidence = match.confidence;
    }

    notifyListeners();
  }

  /// Set reference pressure for floor detection
  void setFloorReference(double pressure, int floorNumber) {
    _referencePressure = pressure;
    _referenceFloor = floorNumber;
  }

  /// Check if floor has changed (using barometer)
  int? checkFloorChange(double currentPressure) {
    if (_referencePressure == null) return null;

    double diff = _referencePressure! - currentPressure;
    int floorsChanged = (diff / FLOOR_HEIGHT_HPA).round();
    int newFloor = _referenceFloor + floorsChanged;

    if (newFloor != currentFloor) {
      currentFloor = newFloor;
      notifyListeners();
      return currentFloor;
    }
    return null;
  }

  /// Calculate Euclidean distance between two 3D points
  double _euclideanDistance(
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) {
    return sqrt(pow(x1 - x2, 2) + pow(y1 - y2, 2) + pow(z1 - z2, 2));
  }
}

enum MatchConfidence { confident, probable, none }

class MatchResult {
  final Node? node;
  final MatchConfidence confidence;
  final double distance;

  MatchResult({this.node, required this.confidence, required this.distance});
}
