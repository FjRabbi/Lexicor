import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import '../models/language_info.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;

  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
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
      await _refreshVoices();
    } catch (e) {
      debugPrint('AudioService init warning: $e');
    }
  }

  Future<void> _refreshVoices() async {
    try {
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
            if (!_cachedVoices.containsKey(prefix) || isLocal) {
              _cachedVoices[prefix] = {'name': name, 'locale': locale};
            }
          }
        }
      }
    } catch (_) {}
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

  String _resolveTtsQueryLang(String langCode) {
    final normalized = langCode.toLowerCase();
    if (normalized == 'en' || normalized.startsWith('en-')) return 'en';
    return LanguageInfo.fromCode(normalized).translateCode;
  }

  Future<void> speak(String text, String langCode) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (!_initialized) {
      await init();
    } else if (_cachedVoices.isEmpty) {
      await _refreshVoices();
    }

    final ttsLang = _resolveLocale(langCode);
    final prefix = ttsLang.split('-').first.toLowerCase();
    final voice = _cachedVoices[prefix];

    try {
      if (_isPlaying) {
        await _flutterTts.stop();
        await _audioPlayer.stop();
      }

      // If the browser/OS has a matching voice (e.g., EN, DE, FR, ZH), use instant native TTS.
      // If NO voice is installed for this language (very common for Arabic on Windows/Chrome),
      // seamlessly fall back to real Google Translate TTS MP3 playback via just_audio!
      if (voice != null) {
        if (_lastLocale != ttsLang) {
          await _flutterTts.setVoice(voice);
          _lastLocale = ttsLang;
        }
        _isPlaying = true;
        await _flutterTts.speak(trimmed);
      } else {
        await _speakViaNetworkFallback(trimmed, langCode);
      }
    } catch (e) {
      debugPrint('Primary TTS failed, trying network audio fallback: $e');
      await _speakViaNetworkFallback(trimmed, langCode);
    }
  }

  Future<void> _speakViaNetworkFallback(String text, String langCode) async {
    try {
      final tl = _resolveTtsQueryLang(langCode);
      final encoded = Uri.encodeComponent(text.length > 200 ? text.substring(0, 200) : text);
      final url =
          'https://translate.googleapis.com/translate_tts?ie=UTF-8&client=gtx&tl=$tl&q=$encoded';
      _isPlaying = true;
      await _audioPlayer.setUrl(url);
      await _audioPlayer.play();
    } catch (e) {
      debugPrint('Network TTS fallback error: $e');
      _isPlaying = false;
    }
  }

  Future<void> playAudio(String text, [String langCode = 'en']) =>
      speak(text, langCode);

  Future<void> stop() async {
    await _flutterTts.stop();
    await _audioPlayer.stop();
    _isPlaying = false;
  }
}
