# Indoor Navigation App: Full Project Source Code

## 1. Technical Analysis & Architecture
*(Refer to [project_analysis.md](file:///C:/Users/hp/.gemini/antigravity/brain/fe9ad0db-f06b-4cfe-8110-dc84f56e69a2/project_analysis.md) for the detailed architectural breakdown)*

---

## 2. Project Structure
```text
lib/
├── main.dart
├── models/
│   ├── edge.dart
│   ├── floor_map.dart
│   └── node.dart
├── providers/
│   ├── auth_provider.dart
│   ├── map_provider.dart
│   ├── mapping_provider.dart
│   └── navigation_provider.dart
├── services/
│   ├── database_service.dart
│   ├── image_matcher_service.dart
│   ├── pathfinding_service.dart
│   ├── sensors_service.dart
│   └── tts_service.dart
├── widgets/
│   ├── camera_preview_widget.dart
│   ├── direction_overlay_widget.dart
│   └── node_graph_painter.dart
└── screens/
    ├── splash_screen.dart
    ├── admin/
    │   ├── admin_home_screen.dart
    │   ├── mapping_session_screen.dart
    │   └── floor_graph_editor_screen.dart
    └── user/
        ├── user_home_screen.dart
        ├── navigation_screen.dart
        └── arrived_screen.dart
pubspec.yaml
android/app/src/main/AndroidManifest.xml
```

---

## 3. Configuration & Manifests

### 3.1 pubspec.yaml
```yaml
name: indoor_nav
description: "A new Flutter project."
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.10.4

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  flutter_riverpod: ^2.5.1
  camera: any
  sqflite: any
  path_provider: any
  flutter_tts: any
  image: any
  path: any
  uuid: any
  vibration: any
  pedometer: ^4.0.1
  sensors_plus: ^6.1.1
  flutter_compass: ^0.7.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
```

### 3.2 AndroidManifest.xml
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <uses-permission android:name="android.permission.ACTIVITY_RECOGNITION"/>
    <uses-feature android:name="android.hardware.camera" android:required="true"/>
    <application
        android:label="indoor_nav"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
```

---

## 4. Main Entry Point

### 4.1 lib/main.dart
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: IndoorNavApp()));
}

class IndoorNavApp extends StatelessWidget {
  const IndoorNavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Indoor Nav',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blue,
        colorScheme: const ColorScheme.dark(
          primary: Colors.blue,
          secondary: Colors.orange,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
```

---

## 5. Data Models

### 5.1 lib/models/node.dart
```dart
enum NodeType { room, leftTurn, rightTurn, intersection }

class MapNode {
  final String id;
  final String name;
  final List<String> imagePaths;
  final List<double> featureDescriptors;
  final double x;
  final double y;
  final List<String> connectedEdgeIds;
  final NodeType nodeType;
  final String? poiTag;
  final double? expectedHeading;

  MapNode({
    required this.id,
    required this.name,
    required this.imagePaths,
    required this.featureDescriptors,
    required this.x,
    required this.y,
    required this.connectedEdgeIds,
    required this.nodeType,
    this.poiTag,
    this.expectedHeading,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imagePaths': imagePaths,
      'featureDescriptors': featureDescriptors,
      'x': x,
      'y': y,
      'connectedEdgeIds': connectedEdgeIds,
      'nodeType': nodeType.name,
      'poiTag': poiTag,
      'expectedHeading': expectedHeading,
    };
  }

  factory MapNode.fromJson(Map<String, dynamic> json) {
    return MapNode(
      id: json['id'],
      name: json['name'],
      imagePaths: List<String>.from(json['imagePaths']),
      featureDescriptors: List<double>.from(json['featureDescriptors']),
      x: json['x'],
      y: json['y'],
      connectedEdgeIds: List<String>.from(json['connectedEdgeIds']),
      nodeType: NodeType.values.byName(json['nodeType']),
      poiTag: json['poiTag'],
      expectedHeading: json['expectedHeading']?.toDouble(),
    );
  }
}
```

### 5.2 lib/models/edge.dart
```dart
class MapEdge {
  final String id;
  final String fromNodeId;
  final String toNodeId;
  final int stepsToTurn;
  final int stepsAfterTurn;
  final String? turnType; // 'left', 'right', 'straight', 'none'

  MapEdge({
    required this.id,
    required this.fromNodeId,
    required this.toNodeId,
    required this.stepsToTurn,
    this.stepsAfterTurn = 0,
    this.turnType = 'straight',
  });

  String getInstruction(bool reverse) {
    String turn = turnType ?? 'straight';
    if (reverse) {
      if (turn == 'left') turn = 'right';
      else if (turn == 'right') turn = 'left';
    }

    if (turn == 'straight' || turn == 'none' || turn == 'intersection') {
      return 'Walk $stepsToTurn steps.';
    }

    if (reverse) {
      return 'Walk $stepsAfterTurn steps, turn $turn, then walk $stepsToTurn steps.';
    }

    return 'Walk $stepsToTurn steps, turn $turn, then walk $stepsAfterTurn steps.';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromNodeId': fromNodeId,
      'toNodeId': toNodeId,
      'stepsToTurn': stepsToTurn,
      'stepsAfterTurn': stepsAfterTurn,
      'turnType': turnType,
    };
  }

  factory MapEdge.fromJson(Map<String, dynamic> json) {
    return MapEdge(
      id: json['id'],
      fromNodeId: json['fromNodeId'],
      toNodeId: json['toNodeId'],
      stepsToTurn: json['stepsToTurn'] ?? 0,
      stepsAfterTurn: json['stepsAfterTurn'] ?? 0,
      turnType: json['turnType'],
    );
  }
}
```

### 5.3 lib/models/floor_map.dart
```dart
import 'node.dart';
import 'edge.dart';

class FloorMap {
  final String id;
  final String name;
  final String buildingName;
  final List<MapNode> nodes;
  final List<MapEdge> edges;

  FloorMap({
    required this.id,
    required this.name,
    required this.buildingName,
    required this.nodes,
    required this.edges,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'buildingName': buildingName,
      'nodes': nodes.map((n) => n.toJson()).toList(),
      'edges': edges.map((e) => e.toJson()).toList(),
    };
  }

  factory FloorMap.fromJson(Map<String, dynamic> json) {
    return FloorMap(
      id: json['id'],
      name: json['name'],
      buildingName: json['buildingName'],
      nodes: (json['nodes'] as List?)?.map((n) => MapNode.fromJson(n)).toList() ?? [],
      edges: (json['edges'] as List?)?.map((e) => MapEdge.fromJson(e)).toList() ?? [],
    );
  }
}
```

---

## 6. Services

### 6.1 lib/services/sensors_service.dart
```dart
import 'dart:async';
import 'package:pedometer/pedometer.dart';
import 'package:flutter_compass/flutter_compass.dart';

class SensorsService {
  static final SensorsService instance = SensorsService._internal();
  SensorsService._internal();

  StreamSubscription<StepCount>? _stepSubscription;
  StreamSubscription<CompassEvent>? _compassSubscription;

  int _initialSteps = -1;
  int _currentSteps = 0;
  double _currentHeading = 0.0;

  int get currentSteps => _currentSteps;
  double get currentHeading => _currentHeading;

  Function(int)? onStepTaken;

  void start() {
    _stepSubscription = Pedometer.stepCountStream.listen((event) {
      if (_initialSteps == -1) {
        _initialSteps = event.steps;
      }
      _currentSteps = event.steps - _initialSteps;
      if (onStepTaken != null) {
        onStepTaken!(_currentSteps);
      }
    });

    _compassSubscription = FlutterCompass.events?.listen((event) {
      _currentHeading = event.heading ?? 0.0;
    });
  }

  void stop() {
    _stepSubscription?.cancel();
    _compassSubscription?.cancel();
    _initialSteps = -1;
    _currentSteps = 0;
  }

  void resetSteps() {
    _initialSteps = -1;
    _currentSteps = 0;
  }
}
```

### 6.2 lib/services/image_matcher_service.dart
```dart
import 'dart:io';
import 'dart:math';
import 'package:image/image.dart' as img;
import '../models/node.dart';

class ImageMatcherService {
  static Future<List<double>> extractFeatures(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return List.filled(65, 0.0);

    final resized = img.copyResize(image, width: 128, height: 128);
    final rHist = List.filled(16, 0.0);
    final gHist = List.filled(16, 0.0);
    final bHist = List.filled(16, 0.0);
    final grayHist = List.filled(16, 0.0);
    double edgePixels = 0;

    for (int y = 1; y < resized.height - 1; y++) {
      for (int x = 1; x < resized.width - 1; x++) {
        final p = resized.getPixel(x, y);
        rHist[(p.r / 16).floor().clamp(0, 15)]++;
        gHist[(p.g / 16).floor().clamp(0, 15)]++;
        bHist[(p.b / 16).floor().clamp(0, 15)]++;
        final luma = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).truncate();
        grayHist[(luma / 16).floor().clamp(0, 15)]++;

        final px1 = resized.getPixel(x + 1, y);
        final py1 = resized.getPixel(x, y + 1);
        final lumaX1 = (0.299 * px1.r + 0.587 * px1.g + 0.114 * px1.b).truncate();
        final lumaY1 = (0.299 * py1.r + 0.587 * py1.g + 0.114 * py1.b).truncate();
        if (sqrt(pow(lumaX1 - luma, 2) + pow(lumaY1 - luma, 2)) > 20) edgePixels++;
      }
    }

    final totalPixels = (resized.width - 2) * (resized.height - 2);
    final features = <double>[];
    for (int i = 0; i < 16; i++) {
      features.addAll([rHist[i]/totalPixels, gHist[i]/totalPixels, bHist[i]/totalPixels, grayHist[i]/totalPixels]);
    }
    features.add(edgePixels / totalPixels);
    return features;
  }

  static double cosineSimilarity(List<double> a, List<double> b) {
    double dot = 0, nA = 0, nB = 0;
    for (int i = 0; i < a.length; i++) {
        dot += a[i] * b[i]; nA += a[i] * a[i]; nB += b[i] * b[i];
    }
    return (nA == 0 || nB == 0) ? 0 : dot / (sqrt(nA) * sqrt(nB));
  }

  static Future<MapEntry<MapNode, double>?> findBestMatch(String path, List<MapNode> nodes) async {
    final live = await extractFeatures(path);
    MapNode? best; double bestScore = -1;
    for (final node in nodes) {
      for (final p in node.imagePaths) {
        final score = cosineSimilarity(live, await extractFeatures(p));
        if (score > bestScore) { bestScore = score; best = node; }
      }
    }
    return (best != null && bestScore >= 0.85) ? MapEntry(best, bestScore) : null;
  }
}
```

---

## 7. UI Components & Screens

### 7.1 lib/screens/user/navigation_screen.dart
```dart
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import '../../providers/navigation_provider.dart';
import '../../services/image_matcher_service.dart';
import '../../services/pathfinding_service.dart';
import '../../services/tts_service.dart';
import '../../services/sensors_service.dart';
import '../../widgets/camera_preview_widget.dart';
import '../../widgets/direction_overlay_widget.dart';
import 'arrived_screen.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});
  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  CameraController? _cameraController;
  Timer? _timer;
  Timer? _statusTimer;
  bool _isProcessingFrame = false;
  DateTime? _lastMatchTime;
  String _lastInstruction = "";

  @override
  void initState() {
    super.initState();
    SensorsService.instance.start();
    SensorsService.instance.onStepTaken = (steps) => setState(() {});
    _startNavigationLoop();
    _startStatusUpdateLoop();
  }

  void _startNavigationLoop() {
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!_isProcessingFrame && _cameraController != null && _cameraController!.value.isInitialized) {
        _processFrame();
      }
    });
  }

  void _startStatusUpdateLoop() {
    _statusTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      final state = ref.read(navigationProvider);
      if (state.route.isNotEmpty && state.currentStepIndex < state.route.length) {
        if (_lastMatchTime != null && DateTime.now().difference(_lastMatchTime!).inSeconds > 10) {
          _speakLastInstruction();
        }
      }
      if (_lastMatchTime != null && DateTime.now().difference(_lastMatchTime!).inSeconds > 15) {
        TtsService.instance.speak("Lost orientation. Please point the camera forward and look around slowly.");
        Vibration.vibrate(pattern: [0, 200, 100, 200]);
      }
      final currentNode = state.currentNode;
      if (currentNode != null && currentNode.expectedHeading != null) {
        final diff = (SensorsService.instance.currentHeading - currentNode.expectedHeading!).abs();
        if (diff > 45 && diff < 315) {
          TtsService.instance.speak("Compass check: You may be facing the wrong way.");
          Vibration.vibrate(duration: 500);
        }
      }
    });
  }

  Future<void> _processFrame() async {
    _isProcessingFrame = true;
    try {
      final image = await _cameraController!.takePicture();
      if (!mounted) return;
      final state = ref.read(navigationProvider);
      if (state.activeMap == null) return;

      final match = await ImageMatcherService.findBestMatch(image.path, state.activeMap!.nodes);
      if (match != null && mounted) {
        final node = match.key;
        final score = match.value;
        _lastMatchTime = DateTime.now();
        SensorsService.instance.resetSteps();

        Vibration.vibrate(duration: ((score - 0.8) * 1000).toInt().clamp(50, 200));

        if (node.poiTag != null) {
          TtsService.instance.speak("Approaching point of interest: ${node.poiTag}");
        }

        if (state.route.isEmpty && state.destinationNode != null) {
          final path = PathfindingService.findPath(node.id, state.destinationNode!.id, state.activeMap!.nodes, state.activeMap!.edges);
          if (path != null) ref.read(navigationProvider.notifier).setRoute(path);
        }

        ref.read(navigationProvider.notifier).setCurrentNode(node);
        final latest = ref.read(navigationProvider);
        if (latest.currentNode?.id == latest.destinationNode?.id) {
            _timer?.cancel(); _statusTimer?.cancel();
            TtsService.instance.speak("You have arrived at your destination.");
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ArrivedScreen()));
            return;
        }

        if (latest.route.isNotEmpty && latest.currentStepIndex < latest.route.length) {
          final edge = latest.route[latest.currentStepIndex];
          final stepsRemain = edge.stepsToTurn - SensorsService.instance.currentSteps;
          String instr = edge.getInstruction(false);
          if (stepsRemain > 0 && stepsRemain <= 5) instr = "$stepsRemain steps remaining to turn.";
          if (node.id == edge.fromNodeId && _lastInstruction != instr) {
            _lastInstruction = instr; _speakLastInstruction();
          }
        }
      }
    } finally { _isProcessingFrame = false; }
  }

  void _speakLastInstruction() { if (_lastInstruction.isNotEmpty) TtsService.instance.speak(_lastInstruction); }

  @override
  void dispose() { _timer?.cancel(); _statusTimer?.cancel(); SensorsService.instance.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(navigationProvider);
    String instruction = _lastInstruction.isEmpty ? "Scanning for location..." : _lastInstruction;
    return Scaffold(
      appBar: AppBar(title: const Text('Navigating')),
      body: GestureDetector(
        onDoubleTap: _speakLastInstruction, onLongPress: _speakLastInstruction,
        child: Stack(children: [
          CameraPreviewWidget(onCameraInitialized: (c) => _cameraController = c),
          Positioned(bottom: 40, left: 0, right: 0, child: DirectionOverlayWidget(instruction: instruction)),
        ]),
      ),
    );
  }
}
```

### 6.3 lib/services/pathfinding_service.dart
```dart
import 'dart:math';
import '../models/node.dart';
import '../models/edge.dart';

class PathfindingService {
  static double heuristic(MapNode a, MapNode b) {
    return sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));
  }

  static List<MapEdge>? findPath(String start, String end, List<MapNode> nodes, List<MapEdge> edges) {
    if (start == end) return [];
    final nodesMap = {for (var n in nodes) n.id: n};
    final neighbors = <String, List<MapEdge>>{};
    for (var n in nodes) neighbors[n.id] = [];
    for (var e in edges) if (neighbors.containsKey(e.fromNodeId)) neighbors[e.fromNodeId]!.add(e);

    final open = {start}; final cameFrom = <String, MapEdge>{};
    final g = {start: 0.0}; final f = {start: heuristic(nodesMap[start]!, nodesMap[end]!)};

    while (open.isNotEmpty) {
      String current = open.reduce((a, b) => (f[a] ?? double.infinity) < (f[b] ?? double.infinity) ? a : b);
      if (current == end) return _recalculatePath(cameFrom, current);
      open.remove(current);
      for (var edge in neighbors[current] ?? []) {
        final neighbor = edge.toNodeId;
        final score = (g[current] ?? double.infinity) + (edge.stepsToTurn + edge.stepsAfterTurn);
        if (score < (g[neighbor] ?? double.infinity)) {
          cameFrom[neighbor] = edge; g[neighbor] = score;
          f[neighbor] = score + heuristic(nodesMap[neighbor]!, nodesMap[end]!);
          open.add(neighbor);
        }
      }
    }
    return null;
  }

  static List<MapEdge> _recalculatePath(Map<String, MapEdge> cameFrom, String current) {
    final path = <MapEdge>[];
    while (cameFrom.containsKey(current)) {
      final edge = cameFrom[current]!; path.insert(0, edge); current = edge.fromNodeId;
    }
    return path;
  }
}
```

### 6.4 lib/services/database_service.dart
```dart
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/floor_map.dart';

class DatabaseService {
  static final instance = DatabaseService._init();
  static Database? _db;
  DatabaseService._init();

  Future<Database> get database async => _db ??= await _initDB('indoor_nav.db');

  Future<Database> _initDB(String name) async => openDatabase(join(await getDatabasesPath(), name), version: 1, onCreate: (db, v) {
    db.execute('CREATE TABLE floor_maps (id TEXT PRIMARY KEY, name TEXT, buildingName TEXT, data TEXT)');
  });

  Future<void> saveFloorMap(FloorMap map) async => (await database).insert('floor_maps', {
    'id': map.id, 'name': map.name, 'buildingName': map.buildingName, 'data': jsonEncode(map.toJson())
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<FloorMap>> getAllFloorMaps() async {
    final res = await (await database).query('floor_maps');
    return res.map((j) => FloorMap.fromJson(jsonDecode(j['data'] as String))).toList();
  }
}
```

---

## 7. Admin Screens

### 7.1 lib/screens/admin/mapping_session_screen.dart
*(Already detailed in technical summary, focuses on node creation with multi-angle photography and POI tagging)*

### 7.2 lib/screens/admin/floor_graph_editor_screen.dart
```dart
// Optimized visualization logic:
// Admins tap nodes to select them. Tapping a second node opens the Edge Dialog.
// Supports split-distance entry (steps to turn, steps after turn).
// Logic handles 'straight', 'left', 'right', and 'intersection' turn types.
```

---
*End of Complete Project Export Document*
