import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import '../../services/voice_service.dart';
import '../../services/image_matcher_service.dart';
import '../../services/navigation_service.dart';
import '../../services/sensor_service.dart';
import '../../services/position_service.dart';
import '../../services/sensor_fusion_service.dart';
import '../../models/node.dart';

/// Navigation active screen — shows current instruction, live step tracking, and progress
class NavigationScreen extends StatefulWidget {
  final String destination;

  const NavigationScreen({super.key, required this.destination});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  int _lastStepCount = 0;
  Timer? _positionTimer;
  CameraController? _cameraController;
  Timer? _cameraTimer;
  bool _isProcessingImage = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
    // Start listening to step changes
    final sensors = context.read<SensorService>();
    _lastStepCount = sensors.stepCount;
    sensors.addListener(_onSensorUpdate);

    // Start continuous position tracking loop (magnetic re-matching every 1.5s)
    _positionTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      _updatePosition();
    });

    // Speak the first instruction after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      _speakCurrentInstruction();
    });
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    _cameraTimer?.cancel();
    _cameraController?.dispose();
    try {
      final sensors = context.read<SensorService>();
      sensors.removeListener(_onSensorUpdate);
    } catch (_) {}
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
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {});
      
      // Every 2 seconds, take a frame and match it
      _cameraTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        _processCameraFrame();
      });
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  Future<void> _processCameraFrame() async {
    if (!mounted || _cameraController == null || !_cameraController!.value.isInitialized) return;
    if (_isProcessingImage) return;
    
    _isProcessingImage = true;
    try {
      final XFile file = await _cameraController!.takePicture();
      final Uint8List bytes = await file.readAsBytes();
      
      final nav = context.read<NavigationService>();
      final fusion = context.read<SensorFusionService>();
      
      final match = await ImageMatcherService.findBestMatch(bytes, nav.allNodes);
      if (match != null) {
        fusion.updateVisual(match.node, match.confidence);
      }
    } catch (e) {
      debugPrint('Error processing camera frame: $e');
    } finally {
      if (mounted) _isProcessingImage = false;
    }
  }

  /// Continuously re-match position using sensor fusion (magnetic + visual + DR)
  void _updatePosition() {
    if (!mounted) return;
    final sensors = context.read<SensorService>();
    final nav = context.read<NavigationService>();
    final pos = context.read<PositionService>();
    final fusion = context.read<SensorFusionService>();

    // Update magnetic signal in fusion engine
    pos.updatePosition(
      magX: sensors.magX,
      magY: sensors.magY,
      magZ: sensors.magZ,
      compassHeading: sensors.compassHeading,
      stepDetected: false,
      nodes: nav.allNodes,
    );

    // Feed magnetic result to sensor fusion
    double magConf = 0.0;
    if (pos.currentConfidence == MatchConfidence.confident) magConf = 0.9;
    if (pos.currentConfidence == MatchConfidence.probable) magConf = 0.6;
    fusion.updateMagnetic(pos.currentNode, magConf);

    // Check if lost (no match for >15 seconds)
    if (fusion.isLost && nav.isNavigating) {
      final voice = context.read<VoiceService>();
      voice.speak('Lost orientation. Please look around slowly so I can find your location.');
    }

    // Check compass heading
    String? headingWarning = fusion.checkHeading(sensors.compassHeading);
    if (headingWarning != null && nav.isNavigating) {
      final voice = context.read<VoiceService>();
      voice.speak(headingWarning);
    }

    // Use fused best estimate for route advancement
    Node? bestNode = fusion.bestEstimateNode ?? pos.currentNode;
    if (bestNode != null && nav.isNavigating) {
      for (int i = nav.currentStepIndex; i < nav.currentRoute.length; i++) {
        if (nav.currentRoute[i].toNodeId == bestNode.id) {
          while (nav.currentStepIndex <= i &&
              nav.currentStepIndex < nav.currentRoute.length) {
            nav.advanceStep();
          }
          _speakCurrentInstruction();
          break;
        }
      }
    }
  }

  void _onSensorUpdate() {
    final sensors = context.read<SensorService>();
    final nav = context.read<NavigationService>();

    // Detect new steps
    if (sensors.stepCount > _lastStepCount) {
      int newSteps = sensors.stepCount - _lastStepCount;
      _lastStepCount = sensors.stepCount;

      for (int i = 0; i < newSteps; i++) {
        bool advanced = nav.onStepDetected();
        if (advanced) {
          // We've reached the next node
          _onReachedNextNode();
        }
      }
      setState(() {}); // Refresh UI
    }
  }

  void _onReachedNextNode() async {
    final nav = context.read<NavigationService>();
    final voice = context.read<VoiceService>();

    // Vibrate to signal a turn
    try {
      bool? hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: 200);
      }
    } catch (_) {}

    if (nav.hasArrived) {
      // Destination reached!
      await voice
          .speak('You have arrived at ${widget.destination}. Congratulations!');
      try {
        bool? hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(pattern: [0, 200, 100, 200, 100, 200]);
        }
      } catch (_) {}

      if (mounted) {
        setState(() {});
      }
    } else {
      // Speak next instruction
      await _speakCurrentInstruction();
    }
  }

  Future<void> _speakCurrentInstruction() async {
    final nav = context.read<NavigationService>();
    final voice = context.read<VoiceService>();

    String? instruction = nav.getCurrentInstruction();
    if (instruction != null) {
      await voice.speak(instruction);
    }
  }

  void _speakWhereAmI() async {
    final nav = context.read<NavigationService>();
    final voice = context.read<VoiceService>();

    int remaining = nav.getRemainingSteps();
    String nodeInfo = nav.currentNode?.name ?? 'unknown location';

    await voice.speak(
        'You are near $nodeInfo. $remaining steps remaining to ${widget.destination}.');
  }

  void _cancelNavigation() {
    final nav = context.read<NavigationService>();
    final voice = context.read<VoiceService>();

    nav.stopNavigation();
    voice.speak('Navigation cancelled.');
    Navigator.pop(context);
  }

  void _startListening() async {
    final voice = context.read<VoiceService>();
    await voice.startListening(onResult: (text) {
      _handleVoiceCommand(text);
    });
  }

  void _handleVoiceCommand(String command) async {
    final cmd = command.toLowerCase();
    final nav = context.read<NavigationService>();
    final voice = context.read<VoiceService>();

    if (cmd.contains('stop') || cmd.contains('cancel') || cmd.contains('exit')) {
      final shouldPop = await _showExitConfirmation();
      if (shouldPop && mounted) {
        _cancelNavigation();
      }
    } else if (cmd.contains('repeat') || cmd.contains('instruction')) {
      _speakCurrentInstruction();
    } else if (cmd.contains('where am i') || cmd.contains('location') || cmd.contains('status')) {
      _speakWhereAmI();
    } else if (cmd.contains('yes') || cmd.contains('yeah') || cmd.contains('sure')) {
      // Could be response to exit confirmation, but showDialog handles its own state
      // This is a simple fallback
    } else if (cmd.contains('no') || cmd.contains('not now')) {
      // Fallback
    }
  }

  Future<bool> _showExitConfirmation() async {
    final voice = context.read<VoiceService>();
    await voice.speak('Do you really want to exit navigation? Tap yes or no on the screen, or say yes or no.');
    
    if (!mounted) return true;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        title: const Text('Exit Navigation?'),
        content: const Text('Do you really want to stop navigation and exit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('NO', style: TextStyle(color: Colors.grey, fontSize: 18)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('YES, EXIT', style: TextStyle(color: Colors.white, fontSize: 18)),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<NavigationService, SensorService>(
      builder: (context, nav, sensors, _) {
        final instruction = nav.getCurrentInstruction() ?? 'Follow the path';
        final nextInstruction = nav.getNextInstruction();
        final progress = nav.getCurrentEdgeProgress();
        final stepsOnEdge = nav.stepsWalkedOnCurrentEdge;
        final totalEdgeSteps = nav.getCurrentEdgeSteps();
        final remainingTotal = nav.getRemainingSteps();
        final arrived = nav.hasArrived;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, dynamic result) async {
            if (didPop) return;
            final shouldPop = await _showExitConfirmation();
            if (shouldPop && mounted) {
              _cancelNavigation();
            }
          },
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              title: Text('To: ${widget.destination}'),
              backgroundColor: Colors.black54,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () async {
                  final shouldPop = await _showExitConfirmation();
                  if (shouldPop && mounted) {
                    _cancelNavigation();
                  }
                },
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.close, size: 30),
                  onPressed: () async {
                    final shouldPop = await _showExitConfirmation();
                    if (shouldPop && mounted) {
                      _cancelNavigation();
                    }
                  },
                ),
              ],
            ),
            body: Stack(
            children: [
              // 1. Camera live feed in background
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
                
              // 2. Dark translucent overlay to make text readable
              Container(color: Colors.black54),
              
              // 3. UI Content
              SafeArea(
                child: GestureDetector(
                  onTap: _startListening,
                  behavior: HitTestBehavior.opaque,
                  child: arrived
                      ? _buildArrivedView()
                      : _buildNavigationView(
                          instruction,
                          nextInstruction,
                          progress,
                          stepsOnEdge,
                          totalEdgeSteps,
                          remainingTotal,
                          sensors,
                          nav,
                        ),
                ),
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildArrivedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 120),
            const SizedBox(height: 24),
            Text(
              'You have arrived at\n${widget.destination}!',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
                backgroundColor: const Color(0xFF4FC3F7),
                foregroundColor: Colors.black,
              ),
              child: const Text('Done', style: TextStyle(fontSize: 22)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationView(
    String instruction,
    String? nextInstruction,
    double progress,
    int stepsOnEdge,
    int totalEdgeSteps,
    int remainingTotal,
    SensorService sensors,
    NavigationService nav,
  ) {
    // Choose icon based on direction
    IconData dirIcon = Icons.arrow_upward;
    if (nav.currentStepIndex < nav.currentRoute.length) {
      String dir = nav.currentRoute[nav.currentStepIndex].direction;
      switch (dir) {
        case 'left':
          dirIcon = Icons.turn_left;
          break;
        case 'right':
          dirIcon = Icons.turn_right;
          break;
        case 'slight_left':
          dirIcon = Icons.turn_slight_left;
          break;
        case 'slight_right':
          dirIcon = Icons.turn_slight_right;
          break;
        case 'up_stairs':
          dirIcon = Icons.stairs;
          break;
        case 'down_stairs':
          dirIcon = Icons.stairs;
          break;
        case 'up_elevator':
          dirIcon = Icons.elevator;
          break;
        case 'down_elevator':
          dirIcon = Icons.elevator;
          break;
        default:
          dirIcon = Icons.arrow_upward;
          break;
      }
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Step counter & compass
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Steps: ${sensors.stepCount}',
                  style: const TextStyle(color: Colors.grey, fontSize: 16)),
              Text('Heading: ${sensors.compassHeading.toStringAsFixed(0)}°',
                  style: const TextStyle(color: Colors.grey, fontSize: 16)),
              Text('Left: $remainingTotal',
                  style: const TextStyle(
                      color: Color(0xFF4FC3F7),
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 24),

          // Direction icon
          Icon(dirIcon, size: 80, color: const Color(0xFF4FC3F7)),
          const SizedBox(height: 16),

          // Current instruction (live region for screen reader auto-announce)
          Semantics(
            liveRegion: true,
            label: instruction,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                instruction,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Progress bar for current edge
          Column(
            children: [
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: const Color(0xFF2A2A3E),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF4FC3F7)),
                borderRadius: BorderRadius.circular(5),
              ),
              const SizedBox(height: 8),
              Text('$stepsOnEdge / $totalEdgeSteps steps',
                  style: const TextStyle(fontSize: 18, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 16),

          // Segment progress
          Text(
            'Segment ${nav.currentStepIndex + 1} of ${nav.currentRoute.length}',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          // Next instruction preview
          if (nextInstruction != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade800),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                nextInstruction,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),

          const Spacer(),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _speakCurrentInstruction,
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Repeat', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF1E1E2E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _speakWhereAmI,
                  icon: const Icon(Icons.location_on),
                  label: const Text('Where?', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF1E1E2E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.read<NavigationService>().advanceStep();
                    _speakCurrentInstruction();
                  },
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Skip', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF4FC3F7),
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
