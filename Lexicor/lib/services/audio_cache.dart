import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight client-side two-tier audio cache (RAM + SharedPreferences).
/// Uses zero Supabase storage and keeps at most [_maxPersistentEntries] clips
/// on the user's own device/browser so storage stays tiny.
class AudioCache {
  static final AudioCache _instance = AudioCache._internal();
  factory AudioCache() => _instance;
  AudioCache._internal();

  static const String _indexKey = 'lexicor_tts_cache_index';
  static const String _entryPrefix = 'lexicor_tts_clip_';
  static const int _maxMemoryEntries = 60;
  static const int _maxPersistentEntries = 30;
  static const int _maxSingleClipBytes = 40 * 1024; // 40 KB safety cap

  // Insertion-ordered map used as an LRU cache (oldest first, newest last)
  final LinkedHashMap<String, String> _memory = LinkedHashMap<String, String>();
  SharedPreferences? _prefs;
  List<String> _diskIndex = [];
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      _diskIndex = List<String>.from(_prefs?.getStringList(_indexKey) ?? const []);
    } catch (_) {
      _diskIndex = [];
    }
  }

  /// Stable compact key safe for SharedPreferences & localStorage.
  static String buildKey(String langCode, String text) {
    final normalized = '${langCode.toLowerCase()}|${text.trim()}';
    // FNV-1a 32-bit hash encoded as hex for short collision-resistant keys
    int hash = 0x811c9dc5;
    for (final unit in utf8.encode(normalized)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return '${langCode.toLowerCase()}_${hash.toRadixString(16)}_${normalized.length}';
  }

  /// Returns a `data:audio/mpeg;base64,...` URI if cached, or `null` on miss.
  Future<String?> getDataUri(String key) async {
    // Tier 1: instant in-memory hit
    final memHit = _memory.remove(key);
    if (memHit != null) {
      _memory[key] = memHit; // mark most recently used
      return memHit;
    }

    // Tier 2: persistent on-device / browser hit
    await _ensureLoaded();
    try {
      final stored = _prefs?.getString('$_entryPrefix$key');
      if (stored != null && stored.isNotEmpty) {
        _putMemory(key, stored);
        _touchDiskKey(key);
        return stored;
      }
    } catch (_) {}
    return null;
  }

  /// Stores MP3 bytes in memory and (if compact enough) on device/browser disk.
  Future<String> putBytes(String key, Uint8List bytes) async {
    final dataUri = 'data:audio/mpeg;base64,${base64Encode(bytes)}';
    _putMemory(key, dataUri);

    if (bytes.length <= _maxSingleClipBytes) {
      await _ensureLoaded();
      try {
        await _prefs?.setString('$_entryPrefix$key', dataUri);
        _diskIndex.remove(key);
        _diskIndex.add(key);

        while (_diskIndex.length > _maxPersistentEntries) {
          final oldest = _diskIndex.removeAt(0);
          await _prefs?.remove('$_entryPrefix$oldest');
        }
        await _prefs?.setStringList(_indexKey, _diskIndex);
      } catch (_) {
        // Ignore quota errors cleanly so audio playback still succeeds
      }
    }
    return dataUri;
  }

  void _putMemory(String key, String dataUri) {
    _memory.remove(key);
    _memory[key] = dataUri;
    while (_memory.length > _maxMemoryEntries) {
      _memory.remove(_memory.keys.first);
    }
  }

  void _touchDiskKey(String key) {
    if (_diskIndex.contains(key)) {
      _diskIndex.remove(key);
      _diskIndex.add(key);
      _prefs?.setStringList(_indexKey, _diskIndex);
    }
  }

  Future<int> getCachedCount() async {
    await _ensureLoaded();
    return _diskIndex.length;
  }

  Future<void> clear() async {
    _memory.clear();
    await _ensureLoaded();
    try {
      for (final key in _diskIndex) {
        await _prefs?.remove('$_entryPrefix$key');
      }
      _diskIndex.clear();
      await _prefs?.remove(_indexKey);
    } catch (_) {}
  }
}
