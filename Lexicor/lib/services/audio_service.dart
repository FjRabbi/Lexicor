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
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _initialized = false;
  String? _lastVoiceName;

  /// Only stores FAST, locally-installed OS voices (`localService == true`).
  /// Remote browser cloud voices (e.g. "Google Deutsch", "Google 普通话") are skipped
  /// because they add 2-4 seconds of lag; instead those languages use our fast CORS-free TTS proxy.
  final Map<String, Map<String, String>> _localVoices = {};

  bool get isPlaying => _isPlaying;

  AudioService._internal() {
    _flutterTts.setCompletionHandler(() => _isPlaying = false);
    _flutterTts.setCancelHandler(() => _isPlaying = false);
    _flutterTts.setErrorHandler((_) => _isPlaying = false);
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _isPlaying = false;
      }
    });
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _flutterTts.setSpeechRate(kIsWeb ? 1.0 : 0.52);
      await _flutterTts.setVolume(1.0);
      await _refreshLocalVoices();
    } catch (e) {
      debugPrint('AudioService init warning: $e');
    }
  }

  Future<void> _refreshLocalVoices() async {
    try {
      final rawVoices = await _flutterTts.getVoices;
      if (rawVoices is List) {
        for (final v in rawVoices) {
          if (v is Map) {
            final name = v['name']?.toString() ?? '';
            final locale = v['locale']?.toString() ?? '';
            if (name.isEmpty || locale.isEmpty) continue;
            final isLocal = v['localService'] == true ||
                (!kIsWeb && !name.toLowerCase().contains('network'));
            if (!isLocal) continue;
            final prefix = locale.split(RegExp(r'[-_]')).first.toLowerCase();
            _localVoices.putIfAbsent(prefix, () => {'name': name, 'locale': locale});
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
    } else if (_localVoices.isEmpty) {
      await _refreshLocalVoices();
    }

    final prefix = langCode.toLowerCase().split(RegExp(r'[-_]')).first;
    final localVoice = _localVoices[prefix];

    try {
      if (_isPlaying) {
        await _flutterTts.stop();
        await _audioPlayer.stop();
      }

      if (localVoice != null) {
        if (_lastVoiceName != localVoice['name']) {
          await _flutterTts.setVoice(localVoice);
          _lastVoiceName = localVoice['name'];
        }
        _isPlaying = true;
        await _flutterTts.speak(trimmed);
      } else {
        await _speakViaProxy(trimmed, langCode);
      }
    } catch (e) {
      debugPrint('Local TTS failed, using proxy: $e');
      await _speakViaProxy(trimmed, langCode);
    }
  }

  Future<void> _speakViaProxy(String text, String langCode) async {
    try {
      final tl = _resolveTtsQueryLang(langCode);
      final clipped = text.length > 200 ? text.substring(0, 200) : text;
      final url =
          '$_ttsProxyBase?tl=${Uri.encodeComponent(tl)}&q=${Uri.encodeComponent(clipped)}';
      _isPlaying = true;
      await _audioPlayer.setUrl(url);
      await _audioPlayer.play();
    } catch (e) {
      debugPrint('Proxy TTS error: $e');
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
