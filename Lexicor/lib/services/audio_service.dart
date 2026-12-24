import 'dart:convert';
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
  ///
  /// When [waitForCompletion] is true, awaits until playback finishes and
  /// returns the actual (or estimated) playback [Duration]. Returns `null` if
  /// playback was cancelled by a newer call or [stop].
  Future<Duration?> speak(
    String text,
    String langCode, {
    double speed = 1.0,
    bool waitForCompletion = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    await _stopInternal();
    final token = ++_playbackToken;

    final tl = _resolveTtsQueryLang(langCode);
    final clipped = trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
    final cacheKey = AudioCache.buildKey(tl, clipped);
    final clampedSpeed = speed.clamp(0.5, 2.0);
    final startedAt = DateTime.now();

    try {
      // Check local cache first for instant repeat playback
      String? dataUri = await _cache.getDataUri(cacheKey);
      if (token != _playbackToken) return null;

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
        if (token != _playbackToken) return null;

        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          dataUri = await _cache.putBytes(cacheKey, response.bodyBytes);
          if (token != _playbackToken) return null;
        } else {
          throw Exception('TTS proxy returned HTTP ${response.statusCode}');
        }
      }

      final player = AudioPlayer();
      _audioPlayer = player;
      Duration? loadedDuration;
      if (kIsWeb) {
        loadedDuration = await player.setUrl(dataUri);
      } else {
        final comma = dataUri.indexOf(',');
        final bytes = comma != -1
            ? base64Decode(dataUri.substring(comma + 1))
            : Uint8List(0);
        if (bytes.isEmpty) {
          throw Exception('Empty audio bytes');
        }
        // ignore: experimental_member_use
        loadedDuration = await player.setAudioSource(_BytesAudioSource(bytes));
      }
      if (token != _playbackToken) {
        await player.dispose();
        return null;
      }

      if (clampedSpeed != 1.0) {
        try {
          await player.setSpeed(clampedSpeed);
        } catch (_) {}
      }

      final playStartedAt = DateTime.now();
      if (!waitForCompletion) {
        await player.play();
        return loadedDuration;
      }

      // Wait until the clip actually finishes (or is stopped/cancelled).
      final completionFuture = player.processingStateStream.firstWhere(
        (state) => state == ProcessingState.completed,
      );
      await player.play();
      if (token != _playbackToken) return null;

      try {
        await completionFuture.timeout(const Duration(seconds: 25));
      } catch (_) {}

      if (token != _playbackToken) return null;

      if (loadedDuration != null && loadedDuration.inMilliseconds > 0) {
        return Duration(
          milliseconds: (loadedDuration.inMilliseconds / clampedSpeed).round(),
        );
      }
      return DateTime.now().difference(playStartedAt);
    } catch (e) {
      debugPrint('Cached/Proxy TTS failed ($tl), falling back to device TTS: $e');
      if (token != _playbackToken) return null;
      try {
        final locale = langCode.toLowerCase() == 'en'
            ? 'en-US'
            : LanguageInfo.fromCode(langCode).ttsLocale;
        await _flutterTts.setLanguage(locale);
        final baseRate = kIsWeb ? 1.0 : 0.52;
        await _flutterTts.setSpeechRate((baseRate * clampedSpeed).clamp(0.25, 2.0));
        if (waitForCompletion) {
          await _flutterTts.awaitSpeakCompletion(true);
        }
        final playStartedAt = DateTime.now();
        await _flutterTts.speak(clipped);
        if (token != _playbackToken) return null;
        if (waitForCompletion) {
          final elapsed = DateTime.now().difference(playStartedAt);
          if (elapsed.inMilliseconds > 300) return elapsed;
          // Fallback estimate when a platform reports instant return
          final estMs = ((clipped.length * 75) / clampedSpeed).round().clamp(1200, 8000);
          return Duration(milliseconds: estMs);
        }
      } catch (e2) {
        debugPrint('Device TTS fallback error: $e2');
      }
      if (token != _playbackToken) return null;
      return DateTime.now().difference(startedAt);
    }
  }

  Future<void> playAudio(String text, [String langCode = 'en']) =>
      speak(text, langCode);

  Future<int> getCachedClipCount() => _cache.getCachedCount();

  Future<void> clearCache() => _cache.clear();

  Future<void> _stopInternal() async {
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

  /// Cancels any active audio playback immediately and invalidates in-flight calls.
  Future<void> stop() async {
    _playbackToken++;
    await _stopInternal();
  }
}

// ignore: experimental_member_use
class _BytesAudioSource extends StreamAudioSource {
  final Uint8List _bytes;
  _BytesAudioSource(this._bytes);

  @override
  // ignore: experimental_member_use
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final s = start ?? 0;
    final e = end ?? _bytes.length;
    // ignore: experimental_member_use
    return StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: e - s,
      offset: s,
      stream: Stream.value(_bytes.sublist(s, e)),
      contentType: 'audio/mpeg',
    );
  }
}
