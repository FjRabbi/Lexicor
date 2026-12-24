import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/language_info.dart';
import '../../models/models.dart';
import '../../repositories/repository.dart';
import '../../services/audio_service.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

enum _ShadowPhase { idle, playing, pause, done }

enum _PauseMode { short, auto, long }

class ShadowingView extends StatefulWidget {
  final String currentLanguage;
  final bool showPronunciation;

  const ShadowingView({
    super.key,
    required this.currentLanguage,
    required this.showPronunciation,
  });

  @override
  State<ShadowingView> createState() => _ShadowingViewState();
}

class _ShadowingViewState extends State<ShadowingView> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audio = AudioService();
  final TextEditingController _searchController = TextEditingController();

  List<Sentence> _phrases = [];
  int _selectedIndex = 0;
  bool _isLoading = true;
  String _searchQuery = '';

  // Shadowing controls
  int _targetRepeats = 3; // 0 means infinite loop
  double _speed = 1.0;
  _PauseMode _pauseMode = _PauseMode.auto;
  bool _autoAdvance = false;
  late bool _showPronHint;

  // Loop runtime state
  bool _isRunning = false;
  int _loopToken = 0;
  int _currentRep = 0;
  _ShadowPhase _phase = _ShadowPhase.idle;
  double _pauseProgress = 0.0;
  int _pauseRemainingMs = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _showPronHint = widget.showPronunciation;
    _loadPhrases();
  }

  @override
  void didUpdateWidget(ShadowingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _stopShadowing();
      _searchController.clear();
      _searchQuery = '';
      _loadPhrases();
    }
    if (oldWidget.showPronunciation != widget.showPronunciation) {
      _showPronHint = widget.showPronunciation;
    }
  }

  @override
  void dispose() {
    _loopToken++;
    _countdownTimer?.cancel();
    _searchController.dispose();
    _audio.stop();
    super.dispose();
  }

  Future<void> _loadPhrases() async {
    final requestedLang = widget.currentLanguage;
    setState(() => _isLoading = true);
    try {
      final list = await _repo.getFastSentences(requestedLang);
      if (mounted && widget.currentLanguage == requestedLang) {
        setState(() {
          _phrases = list;
          _selectedIndex = 0;
          _phase = _ShadowPhase.idle;
          _currentRep = 0;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && widget.currentLanguage == requestedLang) {
        setState(() => _isLoading = false);
      }
    }
  }

  Duration _computePauseDuration(Duration? clipDuration) {
    final ms = clipDuration?.inMilliseconds ?? 2000;
    switch (_pauseMode) {
      case _PauseMode.short:
        return const Duration(milliseconds: 1500);
      case _PauseMode.auto:
        return Duration(milliseconds: (ms + 800).clamp(1500, 15000));
      case _PauseMode.long:
        return Duration(
          milliseconds: ((ms * 1.3).round() + 1500).clamp(3500, 20000),
        );
    }
  }

  Future<void> _runPauseCountdown(Duration duration, int token) async {
    _countdownTimer?.cancel();
    final totalMs = duration.inMilliseconds.clamp(500, 20000);
    final startedAt = DateTime.now();
    final completer = Completer<void>();

    setState(() {
      _phase = _ShadowPhase.pause;
      _pauseProgress = 0.0;
      _pauseRemainingMs = totalMs;
    });

    _countdownTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted || token != _loopToken) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete();
        return;
      }
      final elapsed = DateTime.now().difference(startedAt).inMilliseconds;
      if (elapsed >= totalMs) {
        timer.cancel();
        setState(() {
          _pauseProgress = 1.0;
          _pauseRemainingMs = 0;
        });
        if (!completer.isCompleted) completer.complete();
      } else {
        setState(() {
          _pauseProgress = (elapsed / totalMs).clamp(0.0, 1.0);
          _pauseRemainingMs = (totalMs - elapsed).clamp(0, totalMs);
        });
      }
    });

    return completer.future;
  }

  Future<void> _startShadowing() async {
    if (_phrases.isEmpty) return;
    _countdownTimer?.cancel();
    await _audio.stop();

    final token = ++_loopToken;
    setState(() {
      _isRunning = true;
      _currentRep = 0;
      _phase = _ShadowPhase.playing;
      _pauseProgress = 0.0;
    });

    while (mounted && token == _loopToken && _phrases.isNotEmpty) {
      final safeIdx = _selectedIndex.clamp(0, _phrases.length - 1);
      final phrase = _phrases[safeIdx];
      final targetRepeats = _targetRepeats;

      setState(() {
        _currentRep++;
        _phase = _ShadowPhase.playing;
        _pauseProgress = 0.0;
      });

      final clipDuration = await _audio.speak(
        phrase.targetText,
        widget.currentLanguage,
        speed: _speed,
        waitForCompletion: true,
      );

      if (!mounted || token != _loopToken) return;

      final pauseDuration = _computePauseDuration(clipDuration);
      await _runPauseCountdown(pauseDuration, token);

      if (!mounted || token != _loopToken) return;

      final finishedThisPhrase =
          targetRepeats > 0 && _currentRep >= targetRepeats;
      if (finishedThisPhrase) {
        if (_autoAdvance && _phrases.length > 1) {
          setState(() {
            _selectedIndex = (_selectedIndex + 1) % _phrases.length;
            _currentRep = 0;
          });
          continue;
        }
        setState(() {
          _isRunning = false;
          _phase = _ShadowPhase.done;
        });
        return;
      }
    }
  }

  Future<void> _stopShadowing() async {
    _loopToken++;
    _countdownTimer?.cancel();
    await _audio.stop();
    if (mounted) {
      setState(() {
        _isRunning = false;
        _phase = _ShadowPhase.idle;
        _pauseProgress = 0.0;
        _pauseRemainingMs = 0;
      });
    }
  }

  void _selectPhrase(int index, {bool restartIfRunning = false}) {
    final wasRunning = _isRunning;
    _loopToken++;
    _countdownTimer?.cancel();
    _audio.stop();
    setState(() {
      _selectedIndex = index.clamp(0, _phrases.length - 1);
      _currentRep = 0;
      _isRunning = false;
      _phase = _ShadowPhase.idle;
      _pauseProgress = 0.0;
    });
    if (restartIfRunning && wasRunning) {
      _startShadowing();
    }
  }

  void _stepPhrase(int delta) {
    if (_phrases.isEmpty) return;
    final next = (_selectedIndex + delta + _phrases.length) % _phrases.length;
    _selectPhrase(next, restartIfRunning: true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final langInfo = LanguageInfo.fromCode(widget.currentLanguage);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_phrases.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.graphic_eq, size: 52, color: cs.primary),
                    const SizedBox(height: 16),
                    const Text(
                      'No phrases to shadow yet',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add phrases on the Dashboard to start shadowing in ${langInfo.name}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _loadPhrases,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final active = _phrases[_selectedIndex.clamp(0, _phrases.length - 1)];
    final pronText = active.phonetics.isNotEmpty
        ? active.phonetics
        : TranslationService.buildEnglishPronunciation(
            active.targetText,
            langInfo.code,
          );

    final query = _searchQuery.trim().toLowerCase();
    final filteredEntries = <({int index, Sentence phrase})>[];
    for (int i = 0; i < _phrases.length; i++) {
      final p = _phrases[i];
      if (query.isEmpty ||
          p.targetText.toLowerCase().contains(query) ||
          p.englishText.toLowerCase().contains(query) ||
          p.phonetics.toLowerCase().contains(query)) {
        filteredEntries.add((index: i, phrase: p));
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Focused Shadowing Stage Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cs.secondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_selectedIndex + 1} of ${_phrases.length} • ${langInfo.name}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSecondary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Pronunciation',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          Switch(
                            value: _showPronHint,
                            onChanged: (v) => setState(() => _showPronHint = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Active Phrase
                      SelectableText(
                        active.targetText,
                        textDirection:
                            langInfo.isRtl ? TextDirection.rtl : TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      if (_showPronHint && pronText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          pronText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: cs.primary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SelectableText(
                        active.englishText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Live Phase Status Banner
                      _ShadowStatusBanner(
                        phase: _phase,
                        currentRep: _currentRep,
                        targetRepeats: _targetRepeats,
                        pauseProgress: _pauseProgress,
                        pauseRemainingMs: _pauseRemainingMs,
                      ),
                      const SizedBox(height: 20),

                      // Primary Playback Controls
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: () => _stepPhrase(-1),
                            tooltip: 'Previous phrase',
                            icon: const Icon(Icons.skip_previous_rounded),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _isRunning
                                  ? _stopShadowing
                                  : _startShadowing,
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor:
                                    _isRunning ? cs.error : cs.primary,
                                foregroundColor:
                                    _isRunning ? cs.onError : cs.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                _isRunning
                                    ? Icons.stop_rounded
                                    : Icons.graphic_eq,
                                size: 20,
                              ),
                              label: Text(
                                _isRunning ? 'Stop' : 'Start Shadowing',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.outlined(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: pronText.isNotEmpty
                                      ? '${active.targetText}\nPronunciation: $pronText'
                                      : active.targetText,
                                ),
                              );
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied phrase!'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            },
                            tooltip: 'Copy phrase',
                            icon: const Icon(Icons.copy_outlined, size: 18),
                          ),
                          const SizedBox(width: 6),
                          IconButton.outlined(
                            onPressed: () => _stepPhrase(1),
                            tooltip: 'Next phrase',
                            icon: const Icon(Icons.skip_next_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Divider(color: cs.outlineVariant, height: 1),
                      const SizedBox(height: 16),

                      // Compact Settings Controls
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          _OptionGroup(
                            label: 'Repeats',
                            children: [
                              for (final rep in [3, 5, 10, 0])
                                ChoiceChip(
                                  label: Text(rep == 0 ? '∞' : '${rep}x'),
                                  selected: _targetRepeats == rep,
                                  onSelected: (_) =>
                                      setState(() => _targetRepeats = rep),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          _OptionGroup(
                            label: 'Speed',
                            children: [
                              for (final spd in [0.75, 1.0, 1.25])
                                ChoiceChip(
                                  label: Text('${spd}x'),
                                  selected: _speed == spd,
                                  onSelected: (_) =>
                                      setState(() => _speed = spd),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          _OptionGroup(
                            label: 'Pause gap',
                            children: [
                              ChoiceChip(
                                label: const Text('Short'),
                                selected: _pauseMode == _PauseMode.short,
                                onSelected: (_) => setState(
                                    () => _pauseMode = _PauseMode.short),
                                visualDensity: VisualDensity.compact,
                              ),
                              ChoiceChip(
                                label: const Text('Auto'),
                                selected: _pauseMode == _PauseMode.auto,
                                onSelected: (_) => setState(
                                    () => _pauseMode = _PauseMode.auto),
                                visualDensity: VisualDensity.compact,
                              ),
                              ChoiceChip(
                                label: const Text('Long'),
                                selected: _pauseMode == _PauseMode.long,
                                onSelected: (_) => setState(
                                    () => _pauseMode = _PauseMode.long),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.playlist_play_rounded,
                            size: 20,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Auto-advance to next phrase',
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Switch(
                            value: _autoAdvance,
                            onChanged: (v) => setState(() => _autoAdvance = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Phrase Picker Header & Search
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  query.isEmpty
                      ? 'Choose a phrase (${_phrases.length})'
                      : 'Choose a phrase (${filteredEntries.length} of ${_phrases.length})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search by English, ${langInfo.name}, or pronunciation...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close, size: 18),
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                clipBehavior: Clip.antiAlias,
                child: filteredEntries.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 32,
                              color: cs.onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No phrases match "$_searchQuery".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: const Text('Clear search'),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredEntries.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: cs.outlineVariant),
                        itemBuilder: (context, listIdx) {
                          final entry = filteredEntries[listIdx];
                          final originalIdx = entry.index;
                          final item = entry.phrase;
                          final isSelected = originalIdx == _selectedIndex;
                          final itemPron = item.phonetics.isNotEmpty
                              ? item.phonetics
                              : TranslationService.buildEnglishPronunciation(
                                  item.targetText,
                                  langInfo.code,
                                );
                          return ListTile(
                            selected: isSelected,
                            selectedTileColor:
                                cs.primary.withValues(alpha: 0.08),
                            onTap: () => _selectPhrase(
                              originalIdx,
                              restartIfRunning: true,
                            ),
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: isSelected
                                  ? cs.primary
                                  : cs.surfaceContainerHighest,
                              foregroundColor: isSelected
                                  ? cs.onPrimary
                                  : cs.onSurfaceVariant,
                              child: Text(
                                '${originalIdx + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              item.targetText,
                              textDirection: langInfo.isRtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_showPronHint && itemPron.isNotEmpty)
                                  Text(
                                    itemPron,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.primary,
                                    ),
                                  ),
                                Text(
                                  item.englishText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            trailing: isSelected && _isRunning
                                ? Icon(
                                    Icons.graphic_eq,
                                    color: cs.primary,
                                    size: 20,
                                  )
                                : Icon(
                                    Icons.play_arrow_rounded,
                                    color: isSelected
                                        ? cs.primary
                                        : cs.onSurfaceVariant,
                                  ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionGroup extends StatelessWidget {
  final String label;
  final List<Widget> children;

  const _OptionGroup({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: children),
      ],
    );
  }
}

class _ShadowStatusBanner extends StatelessWidget {
  final _ShadowPhase phase;
  final int currentRep;
  final int targetRepeats;
  final double pauseProgress;
  final int pauseRemainingMs;

  const _ShadowStatusBanner({
    required this.phase,
    required this.currentRep,
    required this.targetRepeats,
    required this.pauseProgress,
    required this.pauseRemainingMs,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final repLabel = targetRepeats == 0
        ? 'Rep $currentRep'
        : 'Rep $currentRep of $targetRepeats';

    IconData icon;
    Color accent;
    String label;

    switch (phase) {
      case _ShadowPhase.idle:
        icon = Icons.headphones_outlined;
        accent = cs.onSurfaceVariant;
        label = 'Ready. Listen, then repeat during the pause.';
      case _ShadowPhase.playing:
        icon = Icons.volume_up_rounded;
        accent = cs.primary;
        label = 'Listening • $repLabel';
      case _ShadowPhase.pause:
        icon = Icons.record_voice_over_rounded;
        accent = AppTheme.googleAmber;
        final secs = (pauseRemainingMs / 1000).toStringAsFixed(1);
        label = 'Your turn to repeat (${secs}s) • $repLabel';
      case _ShadowPhase.done:
        icon = Icons.check_circle_outline;
        accent = AppTheme.googleGreen;
        label = 'Done! Completed $currentRep repeats.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          if (phase == _ShadowPhase.pause) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pauseProgress,
                minHeight: 5,
                color: AppTheme.googleAmber,
                backgroundColor: AppTheme.googleAmber.withValues(alpha: 0.2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
