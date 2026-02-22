import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/voice_service.dart';

/// Main screen for blind users — voice-first interface
/// Person A owns this file
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _statusText = 'Tap anywhere or say something';
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _initVoice();
  }

  Future<void> _initVoice() async {
    final voice = context.read<VoiceService>();
    await voice.initialize();
    setState(() => _isReady = true);
    await voice.speak('Welcome to Echo Guide. Where would you like to go?');
  }

  void _startListening() async {
    final voice = context.read<VoiceService>();
    setState(() => _statusText = 'Listening...');

    await voice.startListening(onResult: (text) {
      setState(() => _statusText = 'You said: $text');
      _handleVoiceCommand(text);
    });
  }

  void _handleVoiceCommand(String command) {
    // TODO: Person A — implement voice command routing
    // Examples:
    //   "take me to room 301" → start navigation
    //   "where am I" → speak current location
    //   "what's around me" → list nearby places
    //   "help" → emergency mode

    final voice = context.read<VoiceService>();
    voice.speak('You said: $command. Navigation feature coming soon.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Echo Guide'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: GestureDetector(
        // Entire screen is one big tap target
        onTap: _startListening,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xFF121212),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: const Color(0xFF4FC3F7),
                        ),
                    textAlign: TextAlign.center,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
