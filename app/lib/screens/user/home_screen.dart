import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/voice_service.dart';
import '../../services/navigation_service.dart';
import '../../services/sensor_service.dart';
import '../../services/api_service.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import 'navigation_screen.dart';

/// Main screen for blind users — voice-first interface
/// Person A owns this file
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _statusText = 'Tap anywhere or say something';
  bool _isLoadingMap = false;
  List<Building> _buildings = [];
  Building? _selectedBuilding;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    final voice = context.read<VoiceService>();
    await voice.initialize();

    // Start sensors
    final sensors = context.read<SensorService>();
    sensors.startSensors();

    // Load buildings
    try {
      _buildings = await ApiService().getBuildings();
    } catch (e) {
      debugPrint('Could not load buildings: $e');
    }

    await voice.speak(
        'Welcome to Echo Guide. Where would you like to go? Tap the screen and speak your destination.');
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

    // Handle "take me to X" / "go to X" / "navigate to X"
    if (cmd.contains('take me to') ||
        cmd.contains('go to') ||
        cmd.contains('navigate to') ||
        cmd.contains('find')) {
      String dest = cmd
          .replaceAll('take me to', '')
          .replaceAll('go to', '')
          .replaceAll('navigate to', '')
          .replaceAll('find', '')
          .trim();

      if (dest.isEmpty) {
        await voice.speak('Please tell me where you want to go.');
        return;
      }

      await _navigateTo(dest);
      return;
    }

    // Handle "where am I"
    if (cmd.contains('where am i') || cmd.contains('my location')) {
      final sensors = context.read<SensorService>();
      Node? match =
          nav.findNodeByMagnetic(sensors.magX, sensors.magY, sensors.magZ);
      if (match != null) {
        await voice.speak('You are near ${match.name}.');
      } else {
        await voice.speak('I cannot determine your exact location right now.');
      }
      return;
    }

    // Handle "help"
    if (cmd.contains('help')) {
      await voice.speak(
          'You can say: Take me to Room 301. Or: Where am I. Or: What is around me.');
      return;
    }

    // Handle "stop" / "cancel"
    if (cmd.contains('stop') || cmd.contains('cancel')) {
      nav.stopNavigation();
      await voice.speak('Navigation cancelled.');
      setState(() => _statusText = 'Navigation stopped. Tap to try again.');
      return;
    }

    // Default: try to find a matching destination
    await _navigateTo(cmd);
  }

  Future<void> _navigateTo(String destinationName) async {
    final voice = context.read<VoiceService>();
    final nav = context.read<NavigationService>();

    // Load map if not loaded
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

      // Download full map of first building
      setState(() => _isLoadingMap = true);
      try {
        _selectedBuilding = await ApiService().downloadMap(_buildings.first.id);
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
      await voice.speak('I could not find $destinationName. Try another name.');
      setState(() => _statusText = 'Destination "$destinationName" not found');
      return;
    }

    // Find start node (use magnetic matching or fall back to entrance)
    final sensors = context.read<SensorService>();
    Node? startNode =
        nav.findNodeByMagnetic(sensors.magX, sensors.magY, sensors.magZ);
    startNode ??= nav.findNearestEntrance();

    if (startNode == null) {
      await voice.speak('Could not determine your starting location.');
      return;
    }

    // Start navigation
    nav.startNavigation(startNode, destNode);

    if (nav.currentRoute.isEmpty) {
      await voice.speak('I could not find a path to ${destNode.name}.');
      return;
    }

    // Announce route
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
      appBar: AppBar(
        title: const Text('Echo Guide'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: GestureDetector(
        onTap: _startListening,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xFF121212),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isLoadingMap)
                const Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFF4FC3F7)),
                    SizedBox(height: 16),
                    Text('Loading map...',
                        style: TextStyle(color: Colors.grey, fontSize: 18)),
                  ],
                )
              else ...[
                Consumer<VoiceService>(
                  builder: (context, voice, _) {
                    return Icon(
                      Icons.mic,
                      size: 120,
                      color: voice.isListening
                          ? const Color(0xFF4FC3F7)
                          : Colors.grey,
                    );
                  },
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _statusText,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}
