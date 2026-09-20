import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  
  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;
  
  AudioService._internal();

  // Expose completion handler
  void setCompletionHandler(void Function() handler) {
    _flutterTts.setCompletionHandler(() {
      _isPlaying = false;
      handler();
    });
  }
  
  // Map short codes to Google Translate TTS supported tags
  final Map<String, String> _languageMap = {
    'es': 'es-ES',
    'fr': 'fr-FR',
    'de': 'de-DE',
    'it': 'it-IT',
    'pt': 'pt-PT',
    'ru': 'ru-RU',
    'zh': 'zh-CN',
    'ja': 'ja-JP',
    'ar': 'ar-SA',
    'id': 'id-ID',
    'th': 'th-TH',
  };

  Future<void> speak(String text, String langCode) async {
    final ttsLang = _languageMap[langCode] ?? 'en-US';
    try {
      await _flutterTts.setLanguage(ttsLang);
      _isPlaying = true;
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint("Audio playback error: $e");
      _isPlaying = false;
    }
  }

  Future<void> playAudio(String text, [String langCode = 'de']) => speak(text, langCode);

  Future<void> stop() async {
    await _flutterTts.stop();
    _isPlaying = false;
  }
}
