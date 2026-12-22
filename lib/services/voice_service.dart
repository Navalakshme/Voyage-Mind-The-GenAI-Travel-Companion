import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceService {
  static final FlutterTts _tts = FlutterTts();
  static final stt.SpeechToText _speech = stt.SpeechToText();
  static bool _speechInitialized = false;

  // Map 2-letter language code to TTS locale
  static const Map<String, String> _ttsLocaleMap = {
    'en': 'en-US',
    'hi': 'hi-IN',
    'ta': 'ta-IN',
    'te': 'te-IN',
    'kn': 'kn-IN',
    'ml': 'ml-IN',
    'fr': 'fr-FR',
    'es': 'es-ES',
    'de': 'de-DE',
    'ja': 'ja-JP',
    'zh': 'zh-CN',
    'ar': 'ar-SA',
    'pt': 'pt-BR',
    'ru': 'ru-RU',
    'ko': 'ko-KR',
  };

  /// Speak text aloud using Text-to-Speech
  static Future<void> speak(String text, {String langCode = 'en'}) async {
    try {
      final locale = _ttsLocaleMap[langCode] ?? 'en-US';
      await _tts.setLanguage(locale);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.5);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS Error: $e');
    }
  }

  /// Stop any ongoing speech playback
  static Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Initialize Speech-to-Text recognition
  static Future<bool> initSpeech() async {
    if (_speechInitialized) return true;
    try {
      _speechInitialized = await _speech.initialize(
        onError: (val) => debugPrint('STT Error: $val'),
        onStatus: (val) => debugPrint('STT Status: $val'),
      );
      return _speechInitialized;
    } catch (e) {
      debugPrint('STT Init Exception: $e');
      return false;
    }
  }

  /// Start recording and transcribing voice to text
  static Future<void> startListening({
    required Function(String text) onResult,
    Function(bool isListening)? onListeningChanged,
    String? localeId,
  }) async {
    final available = await initSpeech();
    if (!available) {
      onListeningChanged?.call(false);
      return;
    }

    onListeningChanged?.call(true);

    await _speech.listen(
      localeId: localeId,
      onResult: (result) {
        onResult(result.recognizedWords);
        if (result.finalResult) {
          onListeningChanged?.call(false);
        }
      },
    );
  }

  /// Stop active listening
  static Future<void> stopListening({Function(bool isListening)? onListeningChanged}) async {
    if (_speech.isListening) {
      await _speech.stop();
    }
    onListeningChanged?.call(false);
  }

  static bool get isListening => _speech.isListening;
}
