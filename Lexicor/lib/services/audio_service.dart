import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import '../models/language_info.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;

  static const String _ttsProxyBase =
      'https://xkavefrvdrmpjzjrldyd.supabase.co/functions/v1/tts';

  final FlutterTts _flutterTts = FlutterTts();
  AudioPlayer? _audioPlayer;
  int _playbackToken = 0;

  AudioService._internal();

  /// No-op init kept for API compatibility; audio is ready immediately.
  Future<void> init() async {
    try {
      await _flutterTts.setSpeechRate(kIsWeb ? 1.0 : 0.52);
      await _flutterTts.setVolume(1.0);
    } catch (_) {}
  }

  String _resolveTtsQueryLang(String langCode) {
    final normalized = langCode.toLowerCase();
    if (normalized == 'en' || normalized.startsWith('en-')) return 'en';
    return LanguageInfo.fromCode(normalized).translateCode;
  }

  /// Speaks [text] in [langCode] reliably across ALL 12 languages + English.
  ///
  /// Uses a fresh AudioPlayer per request against our CORS-free cached TTS proxy
  /// so switching languages (e.g. Arabic -> Portuguese -> Russian) NEVER replays
  /// stale buffered audio from a previous language, and works identically on Web & Mobile.
  Future<void> speak(String text, String langCode) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final token = ++_playbackToken;
    await stop();
    if (token != _playbackToken) return;

    final tl = _resolveTtsQueryLang(langCode);
    final clipped = trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
    final url =
        '$_ttsProxyBase?tl=${Uri.encodeComponent(tl)}&q=${Uri.encodeComponent(clipped)}';

    try {
      final player = AudioPlayer();
      _audioPlayer = player;
      await player.setUrl(url);
      if (token != _playbackToken) {
        await player.dispose();
        return;
      }
      await player.play();
    } catch (e) {
      debugPrint('Proxy TTS failed ($tl), falling back to device TTS: $e');
      if (token != _playbackToken) return;
      try {
        final locale = langCode.toLowerCase() == 'en'
            ? 'en-US'
            : LanguageInfo.fromCode(langCode).ttsLocale;
        await _flutterTts.setLanguage(locale);
        await _flutterTts.speak(clipped);
      } catch (e2) {
        debugPrint('Device TTS fallback error: $e2');
      }
    }
  }

  Future<void> playAudio(String text, [String langCode = 'en']) =>
      speak(text, langCode);

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (_) {}
    final old = _audioPlayer;
    _audioPlayer = null;
    if (old != null) {
      try {
        await old.stop();
        await old.dispose();
      } catch (_) {}
    }
  }
}
