import '../../services/sensor_fusion_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../../services/voice_service.dart';
import '../../services/navigation_service.dart';
import '../../services/sensor_service.dart';
import '../../services/api_service.dart';
import 'package:camera/camera.dart';
import '../../services/offline_storage_service.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import '../../services/image_matcher_service.dart';
import 'navigation_screen.dart';

/// Main screen for blind users — voice-first interface
/// Implements: U1 (Voice Control), U2 (Building Selection), U14 (Explore Mode)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _AppState { awaitingBuilding, awaitingDestination }

class _HomeScreenState extends State<HomeScreen> {
  String _statusText = 'Loading...';
  bool _isLoadingMap = false;
  List<Building> _buildings = [];
  Building? _selectedBuilding;
  _AppState _appState = _AppState.awaitingBuilding;
  CameraController? _cameraController;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _initServices();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.low,
        enableAudio: false,
      );
      
      await _cameraController!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error initializing camera on home screen: $e');
    }
  }

  Future<void> _initServices() async {
    final voice = context.read<VoiceService>();
    await voice.initialize();
    if (!mounted) return;

    final sensors = context.read<SensorService>();
    sensors.startSensors();

    // Speak welcome IMMEDIATELY — don't wait for network
    // Speak welcome
    await voice.speak('Welcome to Echo Guide. Tap the screen to speak.');

    // Load buildings in the background
    try {
      _buildings = await ApiService().getBuildings();
    } catch (e) {
      debugPrint('Could not load buildings: $e');
    }

    if (!mounted) return;
    if (_buildings.length == 1) {
      // Auto-select the only building
      try {
        final nav = context.read<NavigationService>();

        if (kIsWeb) {
          // sqflite doesn't work on web — use API directly
          _selectedBuilding =
              await ApiService().downloadMap(_buildings.first.id);
        } else {
          // Mobile: use offline cache first, API fallback
          final offline = context.read<OfflineStorageService>();
          _selectedBuilding =
              await offline.getCachedBuilding(_buildings.first.id);
          _selectedBuilding ??=
              await offline.downloadAndCache(_buildings.first.id);
        }

        nav.loadMap(_selectedBuilding!);
        if (mounted) {
          setState(() {
            _appState = _AppState.awaitingDestination;
            _statusText = 'Where would you like to go?';
          });
          await voice.speak('I have loaded the map for ${_selectedBuilding!.name}. Which area would you like to go to? Tap the screen to speak.');
        }
      } catch (e, stack) {
        debugPrint('Could not auto-load building: $e\n$stack');
      }
    } else if (_buildings.length > 1) {
      if (mounted) {
        setState(() {
          _appState = _AppState.awaitingBuilding;
          _statusText = 'Say a building name';
        });
        await voice.speak('Which building would you like to visit? Tap the screen and speak the name of the building.');
      }
    } else {
      await voice.speak('No buildings are available right now. Please check your connection.');
    }
  }

  Future<void> _selectBuilding(Building summary) async {
    final voice = context.read<VoiceService>();
    final nav = context.read<NavigationService>();

    setState(() {
      _isLoadingMap = true;
      _statusText = 'Loading map for ${summary.name}...';
    });

    try {
      if (kIsWeb) {
        // sqflite doesn't work on web — use API directly
        _selectedBuilding = await ApiService().downloadMap(summary.id);
      } else {
        // Mobile: cache-first
        final offline = context.read<OfflineStorageService>();
        _selectedBuilding = await offline.getCachedBuilding(summary.id);
        _selectedBuilding ??= await offline.downloadAndCache(summary.id);
      }

      nav.loadMap(_selectedBuilding!);
      setState(() {
        _appState = _AppState.awaitingDestination;
        _isLoadingMap = false;
        _statusText = 'Where would you like to go?';
      });
      await voice.speak(
          'Map loaded for ${summary.name}. Which area or room would you like to go to? Tap and speak.');
    } catch (e) {
      setState(() {
        _isLoadingMap = false;
        _statusText = 'Failed to load map';
      });
      await voice.speak(
          'Could not load the map for ${summary.name}. Please check your connection.');
    }
  }

  void _startListening() async {
    final voice = context.read<VoiceService>();
    setState(() => _statusText = 'Listening...');

    await voice.startListening(onResult: (text) {
      setState(() => _statusText = 'You said: $text');
      _handleVoiceCommand(text);
    });
  }

  Future<void> _handleVoiceCommand(String command) async {
    final voice = context.read<VoiceService>();
    final nav = context.read<NavigationService>();
    final cmd = command.toLowerCase();

    // ── BUILDING SELECTION STATE ──
    if (_appState == _AppState.awaitingBuilding) {
      Building? match;
      
      // Smart fuzzy matching for building names
      for (var b in _buildings) {
        String bName = b.name.toLowerCase();
        if (cmd.contains(bName) || bName.contains(cmd)) {
          match = b;
          break;
        }
      }
      
      if (match != null) {
        await _selectBuilding(match);
      } else {
        await voice.speak(
            'I couldn\'t find that building. Please say the name again, or say "List buildings".');
        setState(() => _statusText = 'Building not found');
      }
      return;
    }

    // ── DESTINATION / NAVIGATION COMMANDS ──

    // Check if this sounds like a navigation request
    bool isNavIntent = cmd.contains('take me') ||
        cmd.contains('go to') ||
        cmd.contains('navigate') ||
        cmd.contains('find') ||
        cmd.contains('want to go') ||
        cmd.contains('like to go') ||
        cmd.contains('get to') ||
        cmd.contains('where is') ||
        cmd.contains('bring me') ||
        cmd.contains('lead me') ||
        cmd.contains('directions');

    if (isNavIntent) {
      String dest = _extractDestination(cmd);
      if (dest.isEmpty) {
        await voice.speak('Please tell me where you want to go.');
        return;
      }
      await _navigateTo(dest);
      return;
    }

    // "where am I"
    if (cmd.contains('where am i') || cmd.contains('my location')) {
      final sensors = context.read<SensorService>();
      
      Node? match;
      
      // 1. Try Visual Matching first (most accurate if user is holding phone up)
      if (_cameraController != null && _cameraController!.value.isInitialized) {
        try {
          final file = await _cameraController!.takePicture();
          final bytes = await file.readAsBytes();
          final visualMatch = await ImageMatcherService.findBestMatch(bytes, nav.allNodes);
          if (visualMatch != null) {
            match = visualMatch.node;
          }
        } catch (e) {
          debugPrint('Visual match error in home screen: $e');
        }
      }
      
      // 2. Fallback to magnetic if visual failed
      match ??= nav.findNodeByMagnetic(sensors.magX, sensors.magY, sensors.magZ);
      
      if (match != null) {
        await voice.speak('You are near ${match.name}.');
      } else {
        await voice.speak('I cannot determine your exact location right now. Try pointing your camera around.');
      }
      return;
    }

    // U14: "what's around me" / "nearby" / "what is near"
    if (cmd.contains('around me') ||
        cmd.contains('what is near') ||
        cmd.contains("what's near") ||
        cmd.contains('nearby')) {
      await _exploreNearby();
      return;
    }

    // "change building" / "switch building" / "list buildings"
    if (cmd.contains('change building') ||
        cmd.contains('switch building') ||
        cmd.contains('different building') ||
        cmd.contains('list buildings')) {
      nav.stopNavigation();
      setState(() {
        _selectedBuilding = null;
        _appState = _AppState.awaitingBuilding;
        _statusText = 'Say a building name';
      });
      String names = _buildings.map((b) => b.name).join(', ');
      await voice.speak('The available buildings are: $names. Which one would you like to go to?');
      return;
    }

    // "help"
    if (cmd.contains('help')) {
      await voice.speak(
          'You can say: Take me to Room 301. Or: Where am I. Or: What is around me. Or: How far. Or: Stop.');
      return;
    }

    // "stop" / "cancel"
    if (cmd.contains('stop') || cmd.contains('cancel')) {
      nav.stopNavigation();
      await voice.speak('Navigation cancelled.');
      setState(() => _statusText = 'Navigation stopped. Tap to try again.');
      return;
    }

    // "repeat"
    if (cmd.contains('repeat')) {
      String? instruction = nav.getCurrentInstruction();
      if (instruction != null) {
        await voice.speak(instruction);
      } else {
        await voice.speak('No active navigation. Tell me where to go.');
      }
      return;
    }

    // "how far" / "remaining"
    if (cmd.contains('how far') || cmd.contains('remaining')) {
      if (nav.isNavigating) {
        int remaining = nav.getRemainingSteps();
        await voice.speak(
            '$remaining steps remaining to ${nav.destination?.name ?? "destination"}.');
      } else {
        await voice.speak('No active navigation.');
      }
      return;
    }

    // Default: try as a destination name (extract keywords first)
    String extracted = _extractDestination(cmd);
    if (extracted.isNotEmpty) {
      await _navigateTo(extracted);
    } else {
      await voice.speak(
          'I did not understand that. Say: Take me to, followed by a place name. Or say Help.');
    }
  }

  /// Smart NLP extraction — strips natural speech patterns to find the destination
  /// Handles: "I would like to go to the kitchen", "can you take me to room 301",
  /// "where is the restroom", "kitchen", etc.
  String _extractDestination(String command) {
    String text = command.toLowerCase().trim();

    // 1. Remove navigation intent phrases (longest first!)
    const intentPhrases = [
      'i would like to go to',
      'i want to go to',
      'i would like to find',
      'i need to go to',
      'i need to get to',
      'i want to find',
      'can you take me to',
      'could you take me to',
      'please take me to',
      'please navigate to',
      'please find',
      'how do i get to',
      'show me how to get to',
      'give me directions to',
      'navigate me to',
      'directions to',
      'take me to',
      'bring me to',
      'lead me to',
      'navigate to',
      'show me',
      'go to',
      'get to',
      'find',
      'where is',
      'where are',
    ];

    for (var phrase in intentPhrases) {
      if (text.contains(phrase)) {
        text = text.replaceFirst(phrase, '');
        break; // Only remove one (the longest matching)
      }
    }

    // 2. Remove filler/stop words
    const fillers = [
      'the', 'a', 'an', 'please', 'can you', 'could you',
      'i want', 'i need', 'to', 'me', 'for', 'some',
      'nearest', 'closest',
    ];
    for (var filler in fillers) {
      text = text.replaceAll(RegExp('\\b$filler\\b'), '');
    }

    // 3. Clean up extra whitespace
    text = text.trim().replaceAll(RegExp(r'\s+'), ' ');

    return text;
  }

  /// U14: Explore Mode — list nearby locations
  Future<void> _exploreNearby() async {
    final voice = context.read<VoiceService>();
    final nav = context.read<NavigationService>();

    if (_selectedBuilding == null) {
      await voice.speak('Please select a building first.');
      return;
    }

    final sensors = context.read<SensorService>();
    
    Node? currentPos;
    
    // 1. Try Visual Matching for explore mode
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final file = await _cameraController!.takePicture();
        final bytes = await file.readAsBytes();
        final visualMatch = await ImageMatcherService.findBestMatch(bytes, nav.allNodes);
        if (visualMatch != null) {
          currentPos = visualMatch.node;
        }
      } catch (_) {}
    }
    
    // 2. Fallback
    currentPos ??= nav.findNodeByMagnetic(sensors.magX, sensors.magY, sensors.magZ);

    if (currentPos == null) {
      await voice.speak('I cannot determine your location.');
      return;
    }

    // Find nearby nodes connected by edges
    Set<String> nearby = {};
    for (var edge in nav.allEdges) {
      Node? target;
      if (edge.fromNodeId == currentPos.id) {
        target =
            nav.allNodes.where((n) => n.id == edge.toNodeId).firstOrNull;
      } else if (edge.toNodeId == currentPos.id) {
        target =
            nav.allNodes.where((n) => n.id == edge.fromNodeId).firstOrNull;
      }
      if (target != null && target.nodeType != 'junction') {
        nearby.add('${target.name}, ${edge.distanceSteps} steps away');
      }
    }

    if (nearby.isEmpty) {
      await voice.speak('There are no notable locations near you right now.');
    } else {
      String list = nearby.take(5).join('. ');
      await voice.speak('Nearby locations: $list.');
      setState(() => _statusText = 'Nearby: ${nearby.take(5).join(', ')}');
    }
  }

  Future<void> _navigateTo(String destinationName) async {
    final voice = context.read<VoiceService>();
    final nav = context.read<NavigationService>();

    // If no building selected, try to auto-select
    if (_selectedBuilding == null) {
      if (_buildings.isEmpty) {
        setState(() => _isLoadingMap = true);
        try {
          _buildings = await ApiService().getBuildings();
        } catch (e) {
          await voice.speak(
              'Could not connect to the server. Please check your connection.');
          setState(() => _isLoadingMap = false);
          return;
        }
        setState(() => _isLoadingMap = false);
      }
      if (_buildings.isEmpty) {
        await voice.speak('No buildings have been mapped yet.');
        return;
      }
      if (_buildings.length > 1) {
        if (!mounted) return;
        setState(() {
          _appState = _AppState.awaitingBuilding;
          _statusText = 'Say a building name';
        });
        await voice.speak('Please select your building first.');
        return;
      }
      setState(() => _isLoadingMap = true);
      try {
        _selectedBuilding =
            await ApiService().downloadMap(_buildings.first.id);
        nav.loadMap(_selectedBuilding!);
      } catch (e) {
        await voice.speak('Could not load the building map.');
        setState(() => _isLoadingMap = false);
        return;
      }
      setState(() => _isLoadingMap = false);
    }

    // Find destination node
    Node? destNode = nav.findNodeByName(destinationName);
    if (destNode == null) {
      await voice.speak(
          'I could not find $destinationName. Try another name.');
      setState(
          () => _statusText = 'Destination "$destinationName" not found');
      return;
    }

    // Find start node (try visual, then magnetic)
    if (!mounted) return;
    final sensors = context.read<SensorService>();
    
    Node? startNode;
    
    // 1. Visual matching at start
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final file = await _cameraController!.takePicture();
        final bytes = await file.readAsBytes();
        final visualMatch = await ImageMatcherService.findBestMatch(bytes, nav.allNodes);
        if (visualMatch != null) {
          startNode = visualMatch.node;
        }
      } catch (_) {}
    }
    
    // 2. Fallbacks
    startNode ??= nav.findNodeByMagnetic(sensors.magX, sensors.magY, sensors.magZ);

    if (startNode == null) {
      await voice.speak('Could not determine your starting location.');
      return;
    }

    if (!mounted) return;
    if (startNode.id == destNode.id) {
      await voice.speak('You may already be near ${destNode.name}. Please verify your location.');
      return;
    }
    context.read<SensorFusionService>().reset();
    nav.startNavigation(startNode, destNode);

    if (nav.currentRoute.isEmpty) {
      await voice.speak('I could not find a path to ${destNode.name}.');
      return;
    }

    // Announce route summary
    await voice.speak(nav.getRouteSummary());

    // Navigate to the active navigation screen
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NavigationScreen(destination: destNode.name),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Echo Guide'),
        backgroundColor: Colors.black54,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Background Camera Preview
          if (_cameraController != null && _cameraController!.value.isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _cameraController!.value.previewSize?.height ?? 1,
                  height: _cameraController!.value.previewSize?.width ?? 1,
                  child: CameraPreview(_cameraController!),
                ),
              ),
            )
          else
            Container(color: const Color(0xFF121212)),

          // Dark overlay to make text readable
          Container(color: Colors.black54),

          // Main UI overlaid on top
          SafeArea(
            child: Semantics(
              label: 'Echo Guide main screen. Tap anywhere to speak a command.',
              child: GestureDetector(
                onTap: _startListening,
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: Colors.transparent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isLoadingMap)
                  Semantics(
                    label: 'Loading map, please wait',
                    child: const Column(
                      children: [
                        CircularProgressIndicator(color: Color(0xFF4FC3F7)),
                        SizedBox(height: 16),
                        Text('Loading map...',
                            style:
                                TextStyle(color: Colors.grey, fontSize: 18)),
                      ],
                    ),
                  )
                else ...[
                  Consumer<VoiceService>(
                    builder: (context, voice, _) {
                      return Semantics(
                        label: voice.isListening
                            ? 'Microphone active, listening'
                            : 'Tap anywhere to activate microphone',
                        child: Icon(
                          Icons.mic,
                          size: 120,
                          color: voice.isListening
                              ? const Color(0xFF4FC3F7)
                              : Colors.grey,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _statusText,
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  Consumer<VoiceService>(
                    builder: (context, voice, _) {
                      return Text(
                        voice.lastRecognizedText,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: const Color(0xFF4FC3F7)),
                        textAlign: TextAlign.center,
                      );
                    },
                  ),
                  if (_selectedBuilding != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Semantics(
                        label: 'Current building: ${_selectedBuilding!.name}',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2E),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '📍 ${_selectedBuilding!.name}',
                            style: const TextStyle(
                                color: Color(0xFF81C784), fontSize: 14),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    ],
    ),
    );
  }
}
