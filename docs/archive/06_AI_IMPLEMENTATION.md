# NavAid — AI Implementation Plan

**Version:** 1.0  
**Date:** February 22, 2026  

---

## 1. AI Components Overview

NavAid uses **4 AI/algorithm components**, all running **on-device** (no cloud API calls needed):

| # | Component | Purpose | Technology |
|---|---|---|---|
| 1 | **Magnetic Fingerprint Matching** | Determine which zone the user is in | Custom algorithm (Euclidean distance) |
| 2 | **Pedestrian Dead Reckoning (PDR)** | Track continuous movement (steps + direction) | Custom algorithm (sensor fusion) |
| 3 | **OCR — Signboard Reading** | Read store/room name text from camera | Google ML Kit (on-device) |
| 4 | **Object Detection** | Detect obstacles, doors, stairs | YOLOv8-nano (TFLite) |

---

## 2. Component 1: Magnetic Fingerprint Matching

### 2.1 What It Does
Reads the phone's magnetometer (X, Y, Z values in microtesla) and matches the reading to a pre-recorded database to determine which known location the user is closest to.

### 2.2 Algorithm: K-Nearest Neighbor with Euclidean Distance

```
INPUT:  Current magnetometer reading (cx, cy, cz)
        Database of N recorded fingerprints: [(x₁,y₁,z₁), (x₂,y₂,z₂), ..., (xₙ,yₙ,zₙ)]

STEP 1: For each fingerprint i, calculate distance:
        dᵢ = √[(cx - xᵢ)² + (cy - yᵢ)² + (cz - zᵢ)²]

STEP 2: Find the fingerprint with minimum distance:
        best_match = argmin(d₁, d₂, ..., dₙ)

STEP 3: Check confidence:
        if d_best < THRESHOLD_CONFIDENT (1.5):
            → CONFIDENT match: "User is at [location]"
        elif d_best < THRESHOLD_PROBABLE (3.0):
            → PROBABLE match: "User is likely at [location]"
        else:
            → NO match: "Position unknown from magnetic data"

OUTPUT: Matched node ID + confidence level
```

### 2.3 Dart Implementation

```dart
// lib/services/position_service.dart

class MagneticMatcher {
  static const double THRESHOLD_CONFIDENT = 1.5;
  static const double THRESHOLD_PROBABLE = 3.0;

  /// Finds the closest matching node based on magnetic fingerprint
  MatchResult findClosestNode(
    double currentX, double currentY, double currentZ,
    List<Node> nodes,
  ) {
    double bestDistance = double.infinity;
    Node? bestNode;

    for (final node in nodes) {
      if (node.magX == null || node.magY == null || node.magZ == null) continue;

      double distance = _euclideanDistance(
        currentX, currentY, currentZ,
        node.magX!, node.magY!, node.magZ!,
      );

      if (distance < bestDistance) {
        bestDistance = distance;
        bestNode = node;
      }
    }

    if (bestNode == null) {
      return MatchResult(node: null, confidence: Confidence.none, distance: 0);
    }

    Confidence confidence;
    if (bestDistance < THRESHOLD_CONFIDENT) {
      confidence = Confidence.confident;
    } else if (bestDistance < THRESHOLD_PROBABLE) {
      confidence = Confidence.probable;
    } else {
      confidence = Confidence.none;
    }

    return MatchResult(
      node: bestNode,
      confidence: confidence,
      distance: bestDistance,
    );
  }

  double _euclideanDistance(
    double x1, double y1, double z1,
    double x2, double y2, double z2,
  ) {
    return sqrt(pow(x1 - x2, 2) + pow(y1 - y2, 2) + pow(z1 - z2, 2));
  }
}

enum Confidence { confident, probable, none }

class MatchResult {
  final Node? node;
  final Confidence confidence;
  final double distance;
  MatchResult({this.node, required this.confidence, required this.distance});
}
```

### 2.4 Smoothing (Reduce Noise)

Raw magnetometer readings are noisy. Apply a **moving average** filter:

```dart
class MagneticSmoother {
  final int windowSize;
  final List<List<double>> _buffer = [];

  MagneticSmoother({this.windowSize = 10});

  /// Add a reading and get smoothed result
  List<double> smooth(double x, double y, double z) {
    _buffer.add([x, y, z]);
    if (_buffer.length > windowSize) {
      _buffer.removeAt(0);
    }

    double avgX = _buffer.map((r) => r[0]).reduce((a, b) => a + b) / _buffer.length;
    double avgY = _buffer.map((r) => r[1]).reduce((a, b) => a + b) / _buffer.length;
    double avgZ = _buffer.map((r) => r[2]).reduce((a, b) => a + b) / _buffer.length;

    return [avgX, avgY, avgZ];
  }
}
```

**How it works:** Instead of using one reading, average the last 10 readings. This removes random spikes and gives a stable value.

### 2.5 Recording Fingerprints (Admin App)

```dart
class MagneticRecorder {
  final List<List<double>> _recordings = [];

  /// Call this every time magnetometer fires during recording
  void addReading(double x, double y, double z) {
    _recordings.add([x, y, z]);
  }

  /// After 5 seconds of recording, compute the average
  Map<String, double> computeAverage() {
    double avgX = _recordings.map((r) => r[0]).reduce((a, b) => a + b) / _recordings.length;
    double avgY = _recordings.map((r) => r[1]).reduce((a, b) => a + b) / _recordings.length;
    double avgZ = _recordings.map((r) => r[2]).reduce((a, b) => a + b) / _recordings.length;

    return {'mag_x': avgX, 'mag_y': avgY, 'mag_z': avgZ};
  }

  void reset() => _recordings.clear();
}
```

**Recording process:**
1. Admin stands at a node
2. Presses "Record" button
3. App collects magnetometer data for 5 seconds (~50-100 readings)
4. Computes average → stores as node's magnetic fingerprint

---

## 3. Component 2: Pedestrian Dead Reckoning (PDR)

### 3.1 What It Does
Estimates the user's position continuously by counting steps and tracking direction. Works between magnetic fixes.

### 3.2 Sub-Components

#### 3.2.1 Step Detection (Accelerometer)

```dart
class StepDetector {
  static const double STEP_THRESHOLD = 12.0;  // Acceleration threshold
  static const int MIN_STEP_INTERVAL_MS = 300; // Min time between steps

  double _lastMagnitude = 0;
  bool _wasAboveThreshold = false;
  int _lastStepTime = 0;
  int _stepCount = 0;

  /// Call with raw accelerometer data (x, y, z)
  bool detectStep(double ax, double ay, double az) {
    // Calculate total acceleration magnitude
    double magnitude = sqrt(ax * ax + ay * ay + az * az);

    int now = DateTime.now().millisecondsSinceEpoch;

    // Detect a "peak" — acceleration went above threshold then back down
    if (_wasAboveThreshold && magnitude < STEP_THRESHOLD) {
      if (now - _lastStepTime > MIN_STEP_INTERVAL_MS) {
        _stepCount++;
        _lastStepTime = now;
        _wasAboveThreshold = false;
        return true;  // Step detected!
      }
    }

    if (magnitude > STEP_THRESHOLD) {
      _wasAboveThreshold = true;
    }

    _lastMagnitude = magnitude;
    return false;
  }

  int get stepCount => _stepCount;
  void reset() { _stepCount = 0; _lastStepTime = 0; }
}
```

**How it works:**
1. When you walk, your body bounces up and down
2. This creates peaks in accelerometer data
3. Each peak above the threshold = one step
4. Minimum 300ms between steps prevents double-counting

#### 3.2.2 Distance Calculation

```dart
class DistanceCalculator {
  static const double DEFAULT_STEP_LENGTH = 0.7; // meters
  double stepLength;

  DistanceCalculator({this.stepLength = DEFAULT_STEP_LENGTH});

  /// Calculate from user's height (more accurate)
  void calibrateFromHeight(double heightCm) {
    // Average step length ≈ 41.5% of height
    stepLength = (heightCm / 100) * 0.415;
  }

  double stepsToMeters(int steps) => steps * stepLength;
  int metersToSteps(double meters) => (meters / stepLength).round();
}
```

#### 3.2.3 Direction Tracking (Compass + Gyroscope)

```dart
class DirectionTracker {
  double _currentHeading = 0; // degrees, 0 = North

  /// Update from compass (magnetometer-based heading)
  void updateHeading(double compassHeading) {
    _currentHeading = compassHeading; // 0-360 degrees
  }

  /// Get current heading
  double get heading => _currentHeading;

  /// Get human-readable direction
  String get cardinalDirection {
    if (_currentHeading >= 337.5 || _currentHeading < 22.5) return 'North';
    if (_currentHeading < 67.5) return 'Northeast';
    if (_currentHeading < 112.5) return 'East';
    if (_currentHeading < 157.5) return 'Southeast';
    if (_currentHeading < 202.5) return 'South';
    if (_currentHeading < 247.5) return 'Southwest';
    if (_currentHeading < 292.5) return 'West';
    return 'Northwest';
  }

  /// Detect if user has turned (compare to expected heading)
  bool hasTurned(double expectedHeading, {double tolerance = 30}) {
    double diff = (heading - expectedHeading).abs();
    if (diff > 180) diff = 360 - diff;
    return diff > tolerance;
  }
}
```

#### 3.2.4 Position Estimation (Combining Steps + Direction)

```dart
class PositionEstimator {
  double x = 0; // meters from start
  double y = 0; // meters from start

  /// Called every time a step is detected
  void addStep(double headingDegrees, double stepLength) {
    double headingRadians = headingDegrees * pi / 180;
    
    // Convert heading + step to X,Y movement
    // North (0°) = positive Y
    // East (90°) = positive X
    x += stepLength * sin(headingRadians);
    y += stepLength * cos(headingRadians);
  }

  /// Reset position to a known node (after magnetic match)
  void resetToNode(double nodeX, double nodeY) {
    x = nodeX;
    y = nodeY;
  }

  /// Distance from a target point
  double distanceTo(double targetX, double targetY) {
    return sqrt(pow(x - targetX, 2) + pow(y - targetY, 2));
  }
}
```

#### 3.2.5 Floor Detection (Barometer)

```dart
class FloorDetector {
  static const double FLOOR_HEIGHT_HPA = 0.4; // ~0.4 hPa per floor

  double? _referenceFloorPressure;
  int _currentFloor = 0;

  /// Set reference pressure at starting floor
  void setReference(double pressureHpa, int floorNumber) {
    _referenceFloorPressure = pressureHpa;
    _currentFloor = floorNumber;
  }

  /// Check if floor has changed
  int? checkFloorChange(double currentPressure) {
    if (_referenceFloorPressure == null) return null;

    double diff = _referenceFloorPressure! - currentPressure;
    int floorsChanged = (diff / FLOOR_HEIGHT_HPA).round();
    int newFloor = _currentFloor + floorsChanged;

    if (newFloor != _currentFloor) {
      _currentFloor = newFloor;
      return _currentFloor;
    }
    return null; // No change
  }
}
```

---

## 4. Component 3: OCR — Signboard Reading

### 4.1 What It Does
Reads text from store signboards using the camera to confirm the user has arrived at the correct location.

### 4.2 Implementation

```dart
// lib/services/camera_service.dart
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class SignboardReader {
  final textRecognizer = TextRecognizer();

  /// Process a camera frame and extract text
  Future<List<String>> readText(InputImage image) async {
    final recognizedText = await textRecognizer.processImage(image);

    List<String> detectedTexts = [];
    for (TextBlock block in recognizedText.blocks) {
      detectedTexts.add(block.text);
    }
    return detectedTexts;
  }

  /// Check if any detected text matches target signboard
  bool matchesSignboard(List<String> detectedTexts, String targetText) {
    String targetLower = targetText.toLowerCase();
    for (String text in detectedTexts) {
      if (text.toLowerCase().contains(targetLower)) {
        return true; // Match found!
      }
    }
    return false;
  }

  void dispose() => textRecognizer.close();
}
```

### 4.3 When to Activate OCR
- Activate when user is **within 5 steps** of destination node
- Process **one frame per second** (not every frame — saves battery)
- Automatically deactivate after confirmed match or after 30 seconds

---

## 5. Component 4: Object Detection

### 5.1 What It Does
Detects obstacles and landmarks (doors, stairs, people, chairs) in the camera feed to provide warning voice alerts.

### 5.2 Model: YOLOv8-nano

| Property | Value |
|---|---|
| Model | YOLOv8-nano |
| Format | TensorFlow Lite (.tflite) |
| Size | ~6 MB |
| Input | 320×320 RGB image |
| Output | Bounding boxes + class labels + confidence scores |
| Speed | ~80-120ms per frame on mid-range phone |
| Classes | Person, chair, door, stairs, table, potted plant, suitcase, etc. |

### 5.3 How to Get the Model

```bash
# On your development machine (Python)
pip install ultralytics

# Export YOLOv8-nano to TFLite format
from ultralytics import YOLO
model = YOLO('yolov8n.pt')
model.export(format='tflite', imgsz=320)
# This creates yolov8n_float16.tflite
```

Place the file in `assets/models/yolov8n.tflite`

### 5.4 Implementation

```dart
// lib/services/camera_service.dart

class ObstacleDetector {
  late Interpreter _interpreter;
  bool _isLoaded = false;

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset('models/yolov8n.tflite');
    _isLoaded = true;
  }

  /// Detect objects in camera frame
  Future<List<DetectedObject>> detect(CameraImage image) async {
    if (!_isLoaded) return [];

    // 1. Preprocess: resize to 320x320, normalize to 0-1
    var input = preprocessImage(image, 320, 320);

    // 2. Run inference
    var output = List.filled(1 * 25200 * 85, 0.0).reshape([1, 25200, 85]);
    _interpreter.run(input, output);

    // 3. Post-process: filter by confidence, apply NMS
    return postProcess(output, confidenceThreshold: 0.5);
  }

  /// Generate voice alert from detected objects
  String? generateAlert(List<DetectedObject> objects) {
    for (var obj in objects) {
      // Only alert for obstacles in the user's path (center of frame)
      if (obj.isCenterFrame && obj.confidence > 0.6) {
        String position = obj.isLeft ? "left" : obj.isRight ? "right" : "ahead";
        return "${obj.label} on your $position";
      }
    }
    return null; // Nothing to alert
  }
}

class DetectedObject {
  final String label;     // "person", "chair", "door"
  final double confidence; // 0.0 to 1.0
  final Rect boundingBox;  // Position in frame

  bool get isCenterFrame =>
    boundingBox.center.dx > 0.3 && boundingBox.center.dx < 0.7;
  bool get isLeft => boundingBox.center.dx < 0.4;
  bool get isRight => boundingBox.center.dx > 0.6;

  DetectedObject({required this.label, required this.confidence, required this.boundingBox});
}
```

### 5.5 When to Run Object Detection
- Run during **active navigation** only
- Process **2-3 frames per second** (not every frame)
- Only generate voice alerts every **5 seconds minimum** (avoid alert fatigue)

---

## 6. Putting It All Together: The Position Engine

```dart
// lib/services/position_service.dart

class PositionEngine {
  final MagneticMatcher magneticMatcher;
  final StepDetector stepDetector;
  final DirectionTracker directionTracker;
  final PositionEstimator positionEstimator;
  final FloorDetector floorDetector;
  final MagneticSmoother smoother;

  Node? currentNearestNode;
  int currentFloor = 0;

  /// Called every sensor update (~10 times per second)
  void onSensorUpdate({
    required double magX, required double magY, required double magZ,
    required double accelX, required double accelY, required double accelZ,
    required double compassHeading,
    double? pressure,
    required List<Node> allNodes,
  }) {
    // 1. Smooth magnetic reading
    var smoothed = smoother.smooth(magX, magY, magZ);

    // 2. Try magnetic matching
    var magResult = magneticMatcher.findClosestNode(
      smoothed[0], smoothed[1], smoothed[2],
      allNodes.where((n) => n.floorId == currentFloor).toList(),
    );

    if (magResult.confidence == Confidence.confident) {
      // Strong magnetic match → reset position
      currentNearestNode = magResult.node;
      positionEstimator.resetToNode(
        magResult.node!.xPosition, magResult.node!.yPosition,
      );
    }

    // 3. Track direction
    directionTracker.updateHeading(compassHeading);

    // 4. Detect steps and update position
    if (stepDetector.detectStep(accelX, accelY, accelZ)) {
      positionEstimator.addStep(
        directionTracker.heading,
        DistanceCalculator.DEFAULT_STEP_LENGTH,
      );
    }

    // 5. Check floor change
    if (pressure != null) {
      int? newFloor = floorDetector.checkFloorChange(pressure);
      if (newFloor != null) {
        currentFloor = newFloor;
      }
    }
  }
}
```

---

## 7. Navigation Algorithm (Dijkstra)

```dart
// lib/services/navigation_service.dart

class NavigationEngine {
  /// Find shortest path from startNode to endNode
  List<Edge> findShortestPath(Node start, Node end, List<Node> nodes, List<Edge> edges) {
    // Build adjacency list
    Map<int, List<Edge>> adjacency = {};
    for (var edge in edges) {
      adjacency.putIfAbsent(edge.fromNodeId, () => []).add(edge);
      // Add reverse direction too (edges are bidirectional)
      adjacency.putIfAbsent(edge.toNodeId, () => []).add(Edge(
        fromNodeId: edge.toNodeId,
        toNodeId: edge.fromNodeId,
        distanceSteps: edge.distanceSteps,
        direction: _reverseDirection(edge.direction),
        instruction: _reverseInstruction(edge),
      ));
    }

    // Dijkstra's algorithm
    Map<int, double> distances = {};
    Map<int, Edge?> previousEdge = {};
    var queue = PriorityQueue<int>((a, b) =>
      (distances[a] ?? double.infinity).compareTo(distances[b] ?? double.infinity));

    for (var node in nodes) {
      distances[node.id] = double.infinity;
    }
    distances[start.id] = 0;
    queue.add(start.id);

    while (queue.isNotEmpty) {
      int currentId = queue.removeFirst();

      if (currentId == end.id) break; // Found destination!

      for (var edge in adjacency[currentId] ?? []) {
        double newDist = distances[currentId]! + edge.distanceSteps;
        if (newDist < (distances[edge.toNodeId] ?? double.infinity)) {
          distances[edge.toNodeId] = newDist;
          previousEdge[edge.toNodeId] = edge;
          queue.add(edge.toNodeId);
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

  /// Convert path to voice instructions
  List<String> pathToInstructions(List<Edge> path) {
    return path.map((edge) => edge.instruction).toList();
    // Example output:
    // ["Walk straight for 15 steps",
    //  "Turn right and walk 12 steps",
    //  "You have arrived at KFC"]
  }
}
```

---

## 8. Priority Order for Implementation

Build in this exact order during the hackathon:

| Order | Component | Time Estimate | Person |
|---|---|---|---|
| 1 | Step Detection (accelerometer) | 1 hour | Person A |
| 2 | Compass Direction | 30 min | Person A |
| 3 | Magnetic Fingerprint Matcher | 1.5 hours | Person B |
| 4 | Magnetic Recording (admin) | 1 hour | Person B |
| 5 | Dijkstra Navigation | 1.5 hours | Person B |
| 6 | Position Estimator (combine all) | 2 hours | Person A+B |
| 7 | Voice Interface (STT + TTS) | 1.5 hours | Person A |
| 8 | Floor Detection (barometer) | 30 min | Person A |
| 9 | OCR Signboard Reading | 1.5 hours | Person A |
| 10 | Object Detection (YOLO) | 2 hours | Person B |
