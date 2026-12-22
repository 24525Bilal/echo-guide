import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import 'dart:async';
import 'dart:typed_data';
import '../../models/node.dart';
import 'package:camera/camera.dart';
import '../../services/voice_service.dart';
import '../../services/image_matcher_service.dart';
import '../../services/navigation_service.dart';
import '../../services/sensor_service.dart';
import '../../services/position_service.dart';
import '../../services/sensor_fusion_service.dart';

/// Navigation active screen — shows current instruction, live step tracking, and progress
class NavigationScreen extends StatefulWidget {
  final String destination;

  const NavigationScreen({super.key, required this.destination});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  late final SensorService _sensors;
  DateTime _lastFix = DateTime.now();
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
    _sensors = context.read<SensorService>();
    _lastStepCount = _sensors.stepCount;
    _sensors.addListener(_onSensorUpdate);

    // Start continuous position tracking loop (magnetic re-matching every 1.5s)
    _positionTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      _updatePosition();
    });

    // Speak the first instruction after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _speakCurrentInstruction();
    });
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    _cameraTimer?.cancel();
    _cameraController?.dispose();
    _sensors.removeListener(_onSensorUpdate);
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (!mounted || cameras.isEmpty) return;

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
    if (!mounted ||
        _cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return;
    }
    if (_isProcessingImage) return;

    _isProcessingImage = true;
    try {
      final XFile file = await _cameraController!.takePicture();
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted) return;

      final nav = context.read<NavigationService>();
      final fusion = context.read<SensorFusionService>();

      final match =
          await ImageMatcherService.findBestMatch(bytes, nav.allNodes);
      if (mounted && match != null) {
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

    if (!nav.tracking) return;
    // Update magnetic signal in fusion engine
    pos.updatePosition(
      magX: sensors.hasFreshReading ? sensors.magMagnitude : 0,
      magY: 0,
      magZ: 0,
      compassHeading: sensors.compassHeading,
      stepDetected: false,
      nodes: nav.allNodes,
    );

    // Feed magnetic result to sensor fusion
    double magConf = 0.0;
    if (pos.currentConfidence == MatchConfidence.confident) magConf = 0.9;
    if (pos.currentConfidence == MatchConfidence.probable) magConf = 0.6;
    fusion.updateMagnetic(pos.currentNode, magConf);

    final match = fusion.bestEstimateNode;
    if (match != null &&
        (match.id == nav.currentNode?.id ||
            match.id == nav.currentRoute[nav.currentStepIndex].toNodeId)) {
      _lastFix = DateTime.now();
    } else if (DateTime.now().difference(_lastFix) >=
        const Duration(seconds: 15)) {
      if (nav.pause()) _speakCurrentInstruction();
      return;
    }
    if (match != null && nav.matchNextNode(match.id)) {
      _onReachedNextNode();
    }
  }

  void _onSensorUpdate() {
    final sensors = _sensors;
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

    if (!mounted) return;
    if (nav.awaitingConfirmation) {
      // Destination reached!
      await voice.speak(nav.guidance);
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

    await voice.speak(nav.guidance);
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
    final cmd = command.toLowerCase().trim();

    if (!mounted) return;
    final nav = context.read<NavigationService>();
    if (cmd.contains('stop') ||
        cmd.contains('cancel') ||
        cmd.contains('exit')) {
      _cancelNavigation();
    } else if (nav.awaitingConfirmation &&
        (cmd == 'confirm arrival' || cmd == 'yes')) {
      nav.confirmArrival();
      _speakCurrentInstruction();
    } else if (cmd == 'no' ||
        cmd.contains('pause') ||
        cmd.contains('not there')) {
      nav.pause();
      _speakCurrentInstruction();
    } else if (nav.paused && cmd.startsWith('resume from ')) {
      final points = nav.allNodes
          .where((n) => n.name.toLowerCase() == cmd.substring(12).trim());
      if (points.length == 1) {
        _resume(points.single);
      } else {
        _speakCurrentInstruction();
      }
    } else if (nav.tracking &&
        (cmd.contains('where') || cmd.contains('status'))) {
      context.read<VoiceService>().speak(
          'Last waypoint: ${nav.currentNode?.name}. About ${nav.getRemainingSteps()} steps remaining.');
    } else {
      _speakCurrentInstruction();
    }
  }

  void _resume(Node point) {
    final nav = context.read<NavigationService>();
    if (!nav.resumeFrom(point)) {
      const message = 'No route from this location with your current settings.';
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(message)));
      context.read<VoiceService>().speak(message);
      return;
    }
    context.read<SensorFusionService>().reset();
    _lastStepCount = _sensors.stepCount;
    _lastFix = DateTime.now();
    _speakCurrentInstruction();
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationService>();
    final voice = context.watch<VoiceService>();
    return Scaffold(
        appBar: AppBar(title: Text(widget.destination)),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(24), children: [
          Icon(
              nav.paused
                  ? Icons.pause_circle_outline
                  : nav.awaitingConfirmation
                      ? Icons.place_outlined
                      : nav.hasArrived
                          ? Icons.check_circle_outline
                          : Icons.route,
              size: 68,
              color: const Color(0xff88f3ce)),
          const SizedBox(height: 20),
          Semantics(
              header: true,
              child: Text(nav.guidance,
                  style: Theme.of(context).textTheme.headlineMedium)),
          const SizedBox(height: 24),
          if (nav.tracking) ...[
            LinearProgressIndicator(
                value: nav.getCurrentEdgeProgress(),
                semanticsLabel: 'Estimated segment progress'),
            const SizedBox(height: 12),
            Text('About ${nav.getRemainingSteps()} steps remaining'),
            const SizedBox(height: 16),
            FilledButton.icon(
                onPressed: _speakCurrentInstruction,
                icon: const Icon(Icons.volume_up),
                label: const Text('Repeat instruction')),
            TextButton(
                onPressed: () {
                  nav.pause();
                  _speakCurrentInstruction();
                },
                child: const Text('Pause navigation')),
          ],
          if (nav.awaitingConfirmation) ...[
            FilledButton(
                onPressed: () {
                  nav.confirmArrival();
                  _speakCurrentInstruction();
                },
                child: const Text('Confirm arrival')),
            TextButton(
                onPressed: () {
                  nav.pause();
                  _speakCurrentInstruction();
                },
                child: const Text('I’m not there')),
          ],
          if (!nav.hasArrived)
            OutlinedButton.icon(
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(64, 56)),
                onPressed:
                    voice.isListening ? voice.stopListening : _startListening,
                icon: const Icon(Icons.mic),
                label: Text(
                    voice.isListening ? 'Stop listening' : 'Speak a command')),
          TextButton(
              onPressed: nav.hasArrived
                  ? () => Navigator.pop(context)
                  : _cancelNavigation,
              child: Text(nav.hasArrived ? 'Done' : 'End navigation')),
          if (nav.paused) ...[
            const Text(
                'Only choose a location you can verify. Or say “Resume from” and the location name.'),
            for (final point in nav.allNodes)
              ListTile(
                  title: Text('Resume from ${point.name}'),
                  subtitle:
                      Text(nav.floorNames[point.floorId] ?? 'Unknown floor'),
                  onTap: () => _resume(point)),
          ]
        ])));
  }
}
