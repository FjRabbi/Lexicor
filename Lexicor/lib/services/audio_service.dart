import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/language_info.dart';
import 'audio_cache.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;

  static const String _ttsProxyBase =
      'https://xkavefrvdrmpjzjrldyd.supabase.co/functions/v1/tts';

  final FlutterTts _flutterTts = FlutterTts();
  final AudioCache _cache = AudioCache();
  AudioPlayer? _audioPlayer;
  int _playbackToken = 0;

  AudioService._internal();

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

  /// Speaks [text] in [langCode].
  /// 1. Checks the fast client-side cache (RAM, then device/browser disk).
  /// 2. Only calls the TTS proxy on a cache miss, then saves the clip locally.
  /// Uses ZERO Supabase storage.
  Future<void> speak(String text, String langCode) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final token = ++_playbackToken;
    await stop();
    if (token != _playbackToken) return;

    final tl = _resolveTtsQueryLang(langCode);
    final clipped = trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
    final cacheKey = AudioCache.buildKey(tl, clipped);

    try {
      // Check local cache first for instant repeat playback
      String? dataUri = await _cache.getDataUri(cacheKey);
      if (token != _playbackToken) return;

      if (dataUri == null) {
        final accessToken = Supabase.instance.client.auth.currentSession?.accessToken;
        if (accessToken == null || accessToken.isEmpty) {
          throw Exception('Not authenticated for TTS proxy');
        }
        final url =
            '$_ttsProxyBase?tl=${Uri.encodeComponent(tl)}&q=${Uri.encodeComponent(clipped)}';
        final response = await http.get(
          Uri.parse(url),
          headers: {'Authorization': 'Bearer $accessToken'},
        );
        if (token != _playbackToken) return;

        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          dataUri = await _cache.putBytes(cacheKey, response.bodyBytes);
          if (token != _playbackToken) return;
        } else {
          throw Exception('TTS proxy returned HTTP ${response.statusCode}');
        }
      }

      final player = AudioPlayer();
      _audioPlayer = player;
      await player.setUrl(dataUri);
      if (token != _playbackToken) {
        await player.dispose();
        return;
      }
      await player.play();
    } catch (e) {
      debugPrint('Cached/Proxy TTS failed ($tl), falling back to device TTS: $e');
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

  Future<int> getCachedClipCount() => _cache.getCachedCount();

  Future<void> clearCache() => _cache.clear();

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
