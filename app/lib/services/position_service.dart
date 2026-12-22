import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/node.dart';
import '../config/constants.dart';

/// Handles magnetic fingerprint matching using WKNN (Weighted K-Nearest Neighbors)
/// and dead reckoning position tracking
class PositionService extends ChangeNotifier {
  Node? currentNode;
  MatchConfidence currentConfidence = MatchConfidence.none;
  int currentFloor = 0;

  // Position estimator (combination of WKNN and Dead Reckoning)
  double estimatedX = 0;
  double estimatedY = 0;

  // KNN Configuration
  static const int kValue = 3;

  // Floor detection
  double? _referencePressure;
  int _referenceFloor = 0;

  /// Find the closest matching node based on magnetic magnitude (rotation-invariant)
  MatchResult findClosestNode(
      double magX, double magY, double magZ, List<Node> nodes) {
    double liveMagnitude = sqrt(magX * magX + magY * magY + magZ * magZ);

    if (!liveMagnitude.isFinite || liveMagnitude == 0) {
      return MatchResult(
          node: null,
          confidence: MatchConfidence.none,
          distance: double.infinity);
    }
    List<_Neighbor> neighbors = [];

    for (final node in nodes) {
      if (!node.hasMagneticData ||
          !node.magMagnitude!.isFinite ||
          node.magMagnitude! <= 0) {
        continue;
      }
      double distance = (liveMagnitude - node.magMagnitude!).abs();
      neighbors.add(_Neighbor(node: node, distance: distance));
    }

    if (neighbors.isEmpty) {
      return MatchResult(
          node: null, confidence: MatchConfidence.none, distance: 0);
    }

    // Sort by magnetic similarity
    neighbors.sort((a, b) => a.distance.compareTo(b.distance));

    // Get the absolute best for confidence reporting
    final best = neighbors.first;
    // Avoid inventing a location when two fingerprints are nearly tied.
    if (neighbors.length > 1 && neighbors[1].distance - best.distance < 0.5) {
      return MatchResult(
          node: null,
          confidence: MatchConfidence.none,
          distance: best.distance);
    }

    // Adaptive confidence threshold using node's std_dev
    double confidentThreshold = best.node.magStdDev != null
        ? max(thresholdConfident, best.node.magStdDev! * 2)
        : thresholdConfident;
    double probableThreshold = best.node.magStdDev != null
        ? max(thresholdProbable, best.node.magStdDev! * 3)
        : thresholdProbable;

    MatchConfidence confidence;
    if (best.distance < confidentThreshold) {
      confidence = MatchConfidence.confident;
    } else if (best.distance < probableThreshold) {
      confidence = MatchConfidence.probable;
    } else {
      confidence = MatchConfidence.none;
    }

    // Calculate WKNN Interpolated Position
    _calculateWKNNPosition(neighbors.take(kValue).toList());

    return MatchResult(
        node: best.node, confidence: confidence, distance: best.distance);
  }

  /// Weighted K-Nearest Neighbors position calculation
  void _calculateWKNNPosition(List<_Neighbor> neighbors) {
    if (neighbors.isEmpty) return;

    if (neighbors.length == 1) {
      estimatedX = neighbors.first.node.xPosition;
      estimatedY = neighbors.first.node.yPosition;
      return;
    }

    double totalWeight = 0;
    double weightedX = 0;
    double weightedY = 0;

    for (var neighbor in neighbors) {
      // Weight is inverse of distance (add small epsilon to avoid div by zero)
      double weight = 1.0 / (neighbor.distance + 0.1);

      // If we have standard deviation data, use it to further weight confidence
      if (neighbor.node.magStdDev != null) {
        // High std_dev means less reliable node, lower its weight
        weight *= (1.0 / (neighbor.node.magStdDev! + 1.0));
      }

      weightedX += neighbor.node.xPosition * weight;
      weightedY += neighbor.node.yPosition * weight;
      totalWeight += weight;
    }

    estimatedX = weightedX / totalWeight;
    estimatedY = weightedY / totalWeight;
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
    // 1. Try magnetic matching (updates estimatedX/Y via WKNN)
    var match = findClosestNode(magX, magY, magZ, nodes);

    currentConfidence = match.confidence;
    currentNode = currentConfidence == MatchConfidence.none ? null : match.node;
    if (currentNode == null && stepDetected) {
      // 2. Dead reckoning fallback — if no magnetic orientation is found,
      // update position based on last known location + step + heading
      double headingRad =
          (compassHeading - 90) * pi / 180; // Adjusted for map orientation
      estimatedX += defaultStepLength *
          cos(headingRad) *
          50; // 50 pixels per meter approx
      estimatedY += defaultStepLength * sin(headingRad) * 50;
    }

    notifyListeners();
  }

  /// Barometer-based floor detection logic
  void setFloorReference(double pressure, int floorNumber) {
    _referencePressure = pressure;
    _referenceFloor = floorNumber;
  }

  int? checkFloorChange(double currentPressure) {
    if (_referencePressure == null) return null;

    double diff = _referencePressure! - currentPressure;
    int floorsChanged = (diff / floorHeightHpa).round();
    int newFloor = _referenceFloor + floorsChanged;

    if (newFloor != currentFloor) {
      currentFloor = newFloor;
      notifyListeners();
      return currentFloor;
    }
    return null;
  }
}

class _Neighbor {
  final Node node;
  final double distance;
  _Neighbor({required this.node, required this.distance});
}

enum MatchConfidence { confident, probable, none }

class MatchResult {
  final Node? node;
  final MatchConfidence confidence;
  final double distance;

  MatchResult({this.node, required this.confidence, required this.distance});
}
