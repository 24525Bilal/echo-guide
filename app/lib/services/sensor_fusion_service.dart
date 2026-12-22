import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/node.dart';

/// Fuses 3 positioning signals into a single best estimate:
///  1. Magnetic fingerprint matching (magnitude-based)
///  2. Visual matching (camera + cosine similarity)
///  3. Dead reckoning (steps + compass heading)
///
/// Dynamic weighting: if one signal is unreliable, others compensate.
class SensorFusionService extends ChangeNotifier {
  // ─── Current fused state ──────────────────────
  Node? bestEstimateNode;
  double bestConfidence = 0.0;
  String positionSource = 'none'; // 'magnetic', 'visual', 'dead_reckoning'

  // Individual signal states
  Node? _magneticNode;
  double _magneticConfidence = 0.0;
  DateTime? _lastMagneticMatch;

  Node? _visualNode;
  double _visualConfidence = 0.0;
  DateTime? _lastVisualMatch;

  double _drX = 0, _drY = 0;
  (double, double) get estimatedPosition => (_drX, _drY);
  DateTime? _lastStepTime;

  // Lost detection
  bool isLost = false;
  static const int _lostThresholdSeconds = 15;

  // ─── Update signals ───────────────────────────

  /// Call when magnetic matching produces a result
  void updateMagnetic(Node? node, double confidence) {
    _magneticNode = node;
    _magneticConfidence = confidence;
    if (node != null && confidence > 0.3) {
      _lastMagneticMatch = DateTime.now();
    }
    _fuse();
  }

  /// Call when visual/camera matching produces a result
  void updateVisual(Node? node, double confidence) {
    _visualNode = node;
    _visualConfidence = confidence;
    if (node != null && confidence > 0.5) {
      _lastVisualMatch = DateTime.now();
      // Visual match also resets dead reckoning anchor
      _drX = node.xPosition;
      _drY = node.yPosition;
    }
    _fuse();
  }

  /// Call when a step is detected with current compass heading
  void updateDeadReckoning(double compassHeading, double stepLengthMeters) {
    double headingRad = (compassHeading - 90) * pi / 180;
    _drX += stepLengthMeters * cos(headingRad) * 50; // ~50 px/meter
    _drY += stepLengthMeters * sin(headingRad) * 50;
    _lastStepTime = DateTime.now();
    _fuse();
  }

  /// Set initial DR position from a known node
  void setDeadReckoningAnchor(Node node) {
    _drX = node.xPosition;
    _drY = node.yPosition;
  }

  // ─── Fusion logic ─────────────────────────────

  void _fuse() {
    final now = DateTime.now();

    // Calculate time-decayed weights for each signal
    double magWeight = _calcWeight(
      _magneticConfidence,
      _lastMagneticMatch,
      now,
      baseWeight: 0.3,
      decaySeconds: 10,
    );

    double visWeight = _calcWeight(
      _visualConfidence,
      _lastVisualMatch,
      now,
      baseWeight: 0.5,
      decaySeconds: 8,
    );

    double drWeight = _lastStepTime != null ? 0.2 : 0.0;

    // ─── Pick best estimate ───

    bestEstimateNode = null;
    bestConfidence = 0;
    positionSource = 'none';
    if (visWeight > 0.3 && _visualNode != null) {
      bestEstimateNode = _visualNode;
      bestConfidence = _visualConfidence;
      positionSource = 'visual';
    }
    // Magnetic is backup
    else if (magWeight > 0.2 && _magneticNode != null) {
      bestEstimateNode = _magneticNode;
      bestConfidence = _magneticConfidence;
      positionSource = 'magnetic';
    }
    // Dead reckoning is last resort
    else if (drWeight > 0) {
      positionSource = 'dead_reckoning';
      bestConfidence = 0.3;
    }

    // ─── Lost detection ───
    bool wasMagRecent = _lastMagneticMatch != null &&
        now.difference(_lastMagneticMatch!).inSeconds < _lostThresholdSeconds;
    bool wasVisRecent = _lastVisualMatch != null &&
        now.difference(_lastVisualMatch!).inSeconds < _lostThresholdSeconds;

    isLost = !wasMagRecent && !wasVisRecent;

    notifyListeners();
  }

  /// Calculate a time-decayed weight for a signal
  double _calcWeight(
    double confidence,
    DateTime? lastMatch,
    DateTime now, {
    required double baseWeight,
    required int decaySeconds,
  }) {
    if (lastMatch == null || confidence <= 0) return 0.0;
    int elapsed = now.difference(lastMatch).inSeconds;
    if (elapsed > decaySeconds * 2) return 0.0;

    // Linear decay: full weight at 0s, zero at 2×decaySeconds
    double timeFactor = (1.0 - elapsed / (decaySeconds * 2)).clamp(0.0, 1.0);
    return baseWeight * confidence * timeFactor;
  }

  // ─── Compass heading validation ───────────────

  /// Check if the user is facing the expected direction at current node
  /// Returns a warning message if heading is off, null if OK
  String? checkHeading(double currentHeading) {
    if (bestEstimateNode == null) return null;
    if (bestEstimateNode!.expectedHeading == null) return null;

    double diff = (currentHeading - bestEstimateNode!.expectedHeading!).abs();
    // Normalize to 0-180
    if (diff > 180) diff = 360 - diff;

    if (diff > 45) {
      return 'You may be facing the wrong way. Try turning around.';
    }
    return null;
  }

  // ─── Status for UI ────────────────────────────

  String getStatusText() {
    if (isLost) return '⚠️ Lost — look around slowly';
    switch (positionSource) {
      case 'visual':
        return '📷 Position: visual match (${(bestConfidence * 100).toInt()}%)';
      case 'magnetic':
        return '🧲 Position: magnetic match (${(bestConfidence * 100).toInt()}%)';
      case 'dead_reckoning':
        return '👣 Position: estimated from steps';
      default:
        return 'Scanning for position...';
    }
  }

  /// Reset all state
  void reset() {
    bestEstimateNode = null;
    bestConfidence = 0.0;
    positionSource = 'none';
    _magneticNode = null;
    _magneticConfidence = 0.0;
    _lastMagneticMatch = null;
    _visualNode = null;
    _visualConfidence = 0.0;
    _lastVisualMatch = null;
    _drX = 0;
    _drY = 0;
    _lastStepTime = null;
    isLost = false;
    notifyListeners();
  }
}
