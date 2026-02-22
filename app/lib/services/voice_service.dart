import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Handles voice input (speech-to-text) and voice output (text-to-speech)
/// Person A owns this file
class VoiceService extends ChangeNotifier {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  bool _isInitialized = false;
  String _lastRecognizedText = '';

  bool get isListening => _isListening;
  String get lastRecognizedText => _lastRecognizedText;

  /// Initialize speech services
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Setup TTS
    await _tts.setLanguage('en-IN');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    // Setup STT
    _isInitialized = await _stt.initialize(
      onError: (error) {
        debugPrint('STT Error: $error');
        _isListening = false;
        notifyListeners();
      },
    );

    notifyListeners();
  }

  /// Speak text aloud
  Future<void> speak(String text) async {
    // Stop listening while speaking (avoid feedback)
    if (_isListening) {
      await stopListening();
    }
    await _tts.speak(text);
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  /// Start listening for voice input
  Future<void> startListening({required Function(String) onResult}) async {
    if (!_isInitialized) await initialize();

    _isListening = true;
    notifyListeners();

    await _stt.listen(
      onResult: (result) {
        _lastRecognizedText = result.recognizedWords;
        notifyListeners();

        if (result.finalResult) {
          _isListening = false;
          notifyListeners();
          onResult(result.recognizedWords);
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      localeId: 'en_IN',
    );
  }

  /// Stop listening
  Future<void> stopListening() async {
    await _stt.stop();
    _isListening = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _stt.stop();
    _tts.stop();
    super.dispose();
  }
}
