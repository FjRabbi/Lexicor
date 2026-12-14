import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/language_info.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;

  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlaying = false;
  bool _initialized = false;
  String? _lastLocale;
  final Map<String, Map<String, String>> _cachedVoices = {};

  bool get isPlaying => _isPlaying;

  AudioService._internal() {
    _flutterTts.setCompletionHandler(() {
      _isPlaying = false;
    });
    _flutterTts.setCancelHandler(() {
      _isPlaying = false;
    });
    _flutterTts.setErrorHandler((_) {
      _isPlaying = false;
    });
  }

  /// Pre-warms TTS engine & caches fast local voices so button clicks play immediately.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _flutterTts.setSpeechRate(kIsWeb ? 1.0 : 0.52);
      await _flutterTts.setVolume(1.0);
      final rawVoices = await _flutterTts.getVoices;
      if (rawVoices is List) {
        for (final v in rawVoices) {
          if (v is Map) {
            final name = v['name']?.toString() ?? '';
            final locale = v['locale']?.toString() ?? '';
            if (name.isEmpty || locale.isEmpty) continue;
            final prefix = locale.split(RegExp(r'[-_]')).first.toLowerCase();
            final isLocal = v['localService'] == true ||
                !name.toLowerCase().startsWith('google ');
            // Prefer instant local OS voices over slow remote Google cloud voices
            if (!_cachedVoices.containsKey(prefix) || isLocal) {
              _cachedVoices[prefix] = {'name': name, 'locale': locale};
            }
          }
        }
      }
    } catch (e) {
      debugPrint('AudioService init warning: $e');
    }
  }

  void setCompletionHandler(void Function() handler) {
    _flutterTts.setCompletionHandler(() {
      _isPlaying = false;
      handler();
    });
  }

  String _resolveLocale(String langCode) {
    final normalized = langCode.toLowerCase();
    if (normalized == 'en' || normalized.startsWith('en-')) return 'en-US';
    return LanguageInfo.fromCode(normalized).ttsLocale;
  }

  Future<void> speak(String text, String langCode) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (!_initialized) {
      await init();
    }

    final ttsLang = _resolveLocale(langCode);
    final prefix = ttsLang.split('-').first.toLowerCase();

    try {
      // Only stop if currently playing (avoids 300-500ms browser pause on idle stop)
      if (_isPlaying) {
        await _flutterTts.stop();
      }

      if (_lastLocale != ttsLang) {
        final voice = _cachedVoices[prefix];
        if (voice != null) {
          await _flutterTts.setVoice(voice);
        } else {
          await _flutterTts.setLanguage(ttsLang);
        }
        _lastLocale = ttsLang;
      }

      _isPlaying = true;
      await _flutterTts.speak(trimmed);
    } catch (e) {
      debugPrint('Audio playback error: $e');
      _isPlaying = false;
    }
  }

  Future<void> playAudio(String text, [String langCode = 'en']) =>
      speak(text, langCode);

  Future<void> stop() async {
    await _flutterTts.stop();
    _isPlaying = false;
  }
}
