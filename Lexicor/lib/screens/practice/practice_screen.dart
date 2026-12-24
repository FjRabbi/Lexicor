import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../models/language_info.dart';
import '../../models/models.dart';
import '../../repositories/repository.dart';
import '../../services/audio_service.dart';
import '../../services/pronunciation_scorer.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import 'shadowing_view.dart';

enum _PracticeMode { flashcards, shadowing }

class PracticeScreen extends StatefulWidget {
  final String currentLanguage;
  final bool showPronunciation;
  final VoidCallback? onReviewLogged;

  const PracticeScreen({
    super.key,
    required this.currentLanguage,
    required this.showPronunciation,
    this.onReviewLogged,
  });

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audio = AudioService();
  final SpeechToText _speech = SpeechToText();
  final FocusNode _focusNode = FocusNode();

  List<Sentence> _queue = [];
  int _totalSavedCount = 0;
  bool _isFreePractice = false;
  int _index = 0;
  int _reviewed = 0;
  int _gotIt = 0;
  bool _isLoading = true;
  bool _isFlipped = false;
  bool _isAdvancing = false;
  bool _autoPlay = false;
  bool _speechAvailable = false;
  bool _isListening = false;
  String _spokenText = '';
  String? _speechNotice;
  String _activeTargetText = '';
  String _activeLangCode = '';
  DateTime? _listenStartedAt;
  Timer? _speechWatchdog;
  PronunciationScore? _pronScore;
  late bool _showPronHint;
  _PracticeMode _mode = _PracticeMode.flashcards;

  @override
  void initState() {
    super.initState();
    _showPronHint = widget.showPronunciation;
    _ensureSpeechReady();
    _loadQueue();
  }

  @override
  void didUpdateWidget(PracticeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadQueue();
    }
    if (oldWidget.showPronunciation != widget.showPronunciation) {
      _showPronHint = widget.showPronunciation;
    }
  }

  @override
  void dispose() {
    _speechWatchdog?.cancel();
    _speech.stop();
    _focusNode.dispose();
    super.dispose();
  }

  Future<bool> _ensureSpeechReady() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            // Ignore stale notListening events fired right as a new retry starts
            final started = _listenStartedAt;
            final justStarted = started != null &&
                DateTime.now().difference(started).inMilliseconds < 700;
            if (_isListening && !justStarted) {
              _finishListening();
            }
          }
        },
        onError: (err) {
          final started = _listenStartedAt;
          final justStarted = started != null &&
              DateTime.now().difference(started).inMilliseconds < 500;
          if (justStarted && err.errorMsg.toLowerCase().contains('aborted')) {
            return;
          }
          _speechWatchdog?.cancel();
          if (mounted) {
            setState(() {
              _isListening = false;
              if (_spokenText.isEmpty) {
                final msg = err.errorMsg.toLowerCase();
                if (msg.contains('not-allowed') || msg.contains('permission')) {
                  _speechNotice = 'Microphone permission was blocked by your browser.';
                } else if (msg.contains('network') || msg.contains('service')) {
                  _speechNotice = 'Voice recognition is blocked by this browser (Brave disables Web Speech). Use Chrome or Edge for voice.';
                } else if (msg.contains('language')) {
                  _speechNotice = 'Your browser does not support speech recognition for this language.';
                } else {
                  _speechNotice = 'No speech detected. Tap Speak and try again closer to the mic.';
                }
              } else {
                // Score whatever was already captured before the error
                _pronScore = PronunciationScorer.score(
                  target: _activeTargetText,
                  spoken: _spokenText,
                  langCode: _activeLangCode,
                );
              }
            });
          }
        },
      );
      if (mounted) setState(() => _speechAvailable = ok);
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> _finishListening({bool timedOut = false}) async {
    if (!_isListening && !timedOut) return;
    _speechWatchdog?.cancel();
    if (_speech.isListening) {
      try {
        if (timedOut) {
          await _speech.cancel();
        } else {
          await _speech.stop();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _isListening = false;
      if (_spokenText.isNotEmpty && _activeTargetText.isNotEmpty) {
        _pronScore = PronunciationScorer.score(
          target: _activeTargetText,
          spoken: _spokenText,
          langCode: _activeLangCode,
        );
      } else if (timedOut && _spokenText.isEmpty) {
        _speechNotice = 'No voice captured. Check microphone permission or try Chrome/Edge if using Brave.';
      }
    });
  }

  void _armWatchdog(Duration duration) {
    _speechWatchdog?.cancel();
    _speechWatchdog = Timer(duration, () {
      if (_isListening) {
        _finishListening(timedOut: _spokenText.isEmpty);
      }
    });
  }

  Future<void> _toggleSpeakCheck(Sentence card, LanguageInfo langInfo) async {
    if (_isListening) {
      await _finishListening();
      return;
    }

    await _audio.stop();

    // Only stop if recognizer is genuinely still active; avoid firing stale cancel events when idle
    if (_speech.isListening) {
      try {
        await _speech.cancel();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 160));
    }

    final ready = _speechAvailable ? true : await _ensureSpeechReady();
    if (!ready) {
      if (!mounted) return;
      setState(() {
        _speechNotice = 'Speech recognition is not supported in this browser. Try Chrome or Edge.';
      });
      return;
    }

    if (!mounted) return;
    _listenStartedAt = DateTime.now();
    setState(() {
      _isListening = true;
      _spokenText = '';
      _speechNotice = null;
      _pronScore = null;
      _activeTargetText = card.targetText;
      _activeLangCode = langInfo.code;
    });

    // Wait up to 9s for speech to begin
    _armWatchdog(const Duration(seconds: 9));

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted || !_isListening) return;
          final heard = result.recognizedWords.trim();
          if (heard.isNotEmpty) {
            setState(() {
              _spokenText = heard;
              _speechNotice = null;
            });

            // Auto-finish immediately if the user already nailed it (>= 90%),
            // otherwise wait 2.8s after their last spoken word so multi-word sentences aren't cut off!
            final preview = PronunciationScorer.score(
              target: _activeTargetText,
              spoken: heard,
              langCode: _activeLangCode,
            );
            if (preview.percent >= 90) {
              _finishListening();
            } else {
              _armWatchdog(const Duration(milliseconds: 2800));
            }
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: langInfo.ttsLocale,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: false,
        ),
      );
    } catch (_) {
      await _finishListening(timedOut: true);
    }
  }

  void _resetSpeechState() {
    _speechWatchdog?.cancel();
    if (_isListening) {
      _speech.stop();
    }
    _isListening = false;
    _spokenText = '';
    _speechNotice = null;
    _pronScore = null;
  }

  Future<void> _loadQueue({bool practiceAll = false}) async {
    final requestedLang = widget.currentLanguage;
    setState(() {
      _isLoading = true;
      _resetSpeechState();
    });
    try {
      final result = await _repo.getPracticeQueue(
        requestedLang,
        includeAll: practiceAll,
      );
      if (mounted && widget.currentLanguage == requestedLang) {
        setState(() {
          _queue = result.queue;
          _totalSavedCount = result.totalSaved;
          _isFreePractice = practiceAll;
          _index = 0;
          _reviewed = 0;
          _gotIt = 0;
          _isFlipped = false;
          _resetSpeechState();
          _isLoading = false;
        });
        _focusNode.requestFocus();
      }
    } catch (_) {
      if (mounted && widget.currentLanguage == requestedLang) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _rate(bool isEasy) async {
    if (_index >= _queue.length || _isAdvancing) return;
    _isAdvancing = true;
    final card = _queue[_index];

    // Advance immediately with the next card closed (prevents double-tap revealing it)
    setState(() {
      _reviewed++;
      if (isEasy) {
        _gotIt++;
      } else {
        // Re-queue cards marked "Practice Again" later in this session so they are drilled again
        final insertAt = (_index + 3).clamp(_index + 1, _queue.length);
        _queue.insert(insertAt, card);
      }
      _index++;
      _isFlipped = false;
      _resetSpeechState();
    });

    if (_autoPlay && _index < _queue.length) {
      _audio.speak(_queue[_index].targetText, widget.currentLanguage);
    }

    try {
      await _repo.logReview(
        card.id,
        isEasy,
        card.repetitions,
        card.easeFactor,
        card.intervalDays,
        isExtraPractice: _isFreePractice,
      );
      widget.onReviewLogged?.call();
    } catch (_) {
      // Keep UX smooth even if logging has a transient error
    } finally {
      // Small guard window so accidental double-clicks don't trigger on the new card
      await Future.delayed(const Duration(milliseconds: 220));
      _isAdvancing = false;
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _index >= _queue.length || _isAdvancing) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      setState(() => _isFlipped = !_isFlipped);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft && _isFlipped) {
      _rate(false);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight && _isFlipped) {
      _rate(true);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyA) {
      _audio.speak(_queue[_index].targetText, widget.currentLanguage);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _switchMode(_PracticeMode nextMode) {
    if (_mode == nextMode) return;
    _resetSpeechState();
    _audio.stop();
    setState(() => _mode = nextMode);
  }

  Widget _buildModeSwitcher(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ModePill(
              icon: Icons.style_outlined,
              label: 'Flashcards',
              selected: _mode == _PracticeMode.flashcards,
              onTap: () => _switchMode(_PracticeMode.flashcards),
            ),
            const SizedBox(width: 4),
            _ModePill(
              icon: Icons.graphic_eq,
              label: 'Shadowing',
              selected: _mode == _PracticeMode.shadowing,
              onTap: () => _switchMode(_PracticeMode.shadowing),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final switcher = _buildModeSwitcher(context);

    if (_mode == _PracticeMode.shadowing) {
      return Column(
        children: [
          switcher,
          Expanded(
            child: ShadowingView(
              currentLanguage: widget.currentLanguage,
              showPronunciation: widget.showPronunciation,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        switcher,
        Expanded(child: _buildFlashcardsBody(context)),
      ],
    );
  }

  Widget _buildFlashcardsBody(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final langInfo = LanguageInfo.fromCode(widget.currentLanguage);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_queue.isEmpty || _index >= _queue.length) {
      final accuracy = _reviewed > 0 ? ((_gotIt / _reviewed) * 100).round() : 100;
      final hasSaved = _totalSavedCount > 0;
      final title = !hasSaved
          ? 'No phrases yet'
          : (_isFreePractice ? 'Session complete!' : 'Due cards complete!');
      final subtitle = !hasSaved
          ? 'Add phrases on the Dashboard to start practicing in ${langInfo.name}.'
          : (_reviewed > 0
              ? 'Reviewed $_reviewed phrases ($accuracy% Got It) in ${langInfo.name}. You have $_totalSavedCount saved phrases available for extra practice anytime.'
              : 'No scheduled cards are due right now, but you have $_totalSavedCount saved phrases in ${langInfo.name} ready to practice.');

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
                    Icon(
                      hasSaved ? Icons.check_circle_outline : Icons.library_books_outlined,
                      size: 52,
                      color: hasSaved ? AppTheme.googleGreen : cs.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    if (hasSaved) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _loadQueue(practiceAll: true),
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: Text('Practice All $_totalSavedCount Phrases'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () => _loadQueue(practiceAll: false),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Check Due Queue'),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: () => _loadQueue(practiceAll: false),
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

    final card = _queue[_index];
    final progress = (_index + 1) / _queue.length;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Session Header
                Row(
                  children: [
                    Text(
                      'Card ${_index + 1} of ${_queue.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    if (_isFreePractice) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Free Practice',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text('Pronunciation', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    Switch(
                      value: _showPronHint,
                      onChanged: (v) => setState(() => _showPronHint = v),
                    ),
                    const SizedBox(width: 8),
                    Text('Auto-play', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    Switch(
                      value: _autoPlay,
                      onChanged: (v) => setState(() => _autoPlay = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(value: progress, minHeight: 6),
                ),
                const SizedBox(height: 20),

                // Main Flashcard
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (_isAdvancing) return;
                      setState(() => _isFlipped = !_isFlipped);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: cs.secondary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  langInfo.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                'Tap card or press Space',
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 36),
                          SelectableText(
                            card.targetText,
                            textDirection: langInfo.isRtl ? TextDirection.rtl : TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          if (_showPronHint) ...[
                            const SizedBox(height: 10),
                            SelectableText(
                              card.phonetics.isNotEmpty
                                  ? card.phonetics
                                  : TranslationService.buildEnglishPronunciation(
                                      card.targetText,
                                      langInfo.code,
                                    ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: cs.primary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _audio.speak(card.targetText, langInfo.code),
                                icon: Icon(Icons.volume_up, size: 18, color: cs.primary),
                                label: Text('Listen in ${langInfo.name}'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _toggleSpeakCheck(card, langInfo),
                                style: _isListening
                                    ? OutlinedButton.styleFrom(
                                        backgroundColor: cs.primary.withValues(alpha: 0.12),
                                        side: BorderSide(color: cs.primary),
                                      )
                                    : null,
                                icon: Icon(
                                  _isListening ? Icons.check_circle_outline : Icons.mic_none,
                                  size: 18,
                                  color: _isListening ? cs.primary : cs.onSurfaceVariant,
                                ),
                                label: Text(_isListening ? 'Check' : 'Speak'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final pron = card.phonetics.isNotEmpty
                                      ? card.phonetics
                                      : TranslationService.buildEnglishPronunciation(
                                          card.targetText,
                                          langInfo.code,
                                        );
                                  Clipboard.setData(
                                    ClipboardData(text: '${card.targetText}\nPronunciation: $pron'),
                                  );
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text('Copied translation & pronunciation!'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                },
                                icon: Icon(Icons.copy_outlined, size: 16, color: cs.onSurfaceVariant),
                                label: const Text('Copy'),
                              ),
                            ],
                          ),

                          if (_isListening || _pronScore != null || _speechNotice != null) ...[
                            const SizedBox(height: 16),
                            _PronunciationFeedbackBox(
                              isListening: _isListening,
                              langName: langInfo.name,
                              isRtl: langInfo.isRtl,
                              spokenText: _spokenText,
                              notice: _speechNotice,
                              score: _pronScore,
                            ),
                          ],

                          if (_isFlipped) ...[
                            const SizedBox(height: 28),
                            Divider(color: cs.outlineVariant),
                            const SizedBox(height: 24),
                            Text(
                              'ENGLISH MEANING',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: SelectableText(
                                    card.englishText,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  onPressed: () => _audio.speak(card.englishText, 'en'),
                                  tooltip: 'Listen in English',
                                  icon: Icon(Icons.volume_up_outlined, color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 28),
                          if (!_isFlipped)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => setState(() => _isFlipped = true),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Show Answer', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _rate(false),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    child: const Text('Practice Again'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => _rate(true),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    child: const Text('Got It ✓', style: TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? cs.onPrimary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PronunciationFeedbackBox extends StatelessWidget {
  final bool isListening;
  final String langName;
  final bool isRtl;
  final String spokenText;
  final String? notice;
  final PronunciationScore? score;

  const _PronunciationFeedbackBox({
    required this.isListening,
    required this.langName,
    required this.isRtl,
    required this.spokenText,
    required this.notice,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = score?.percent ?? 0;
    final badgeColor = pct >= 85
        ? AppTheme.googleGreen
        : (pct >= 60 ? AppTheme.googleAmber : cs.error);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isListening ? cs.primary : cs.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          if (isListening) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.graphic_eq, size: 16, color: cs.primary),
                const SizedBox(width: 6),
                Text(
                  spokenText.isEmpty ? 'Listening in $langName...' : 'Listening... tap Check when finished',
                  style: TextStyle(fontSize: 13, color: cs.primary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            if (spokenText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                spokenText,
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: cs.onSurface),
              ),
            ],
          ]
          else if (notice != null && score == null)
            Text(
              notice!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            )
          else if (score != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${score!.percent}% ${score!.label}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'You said: ${score!.spoken}',
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
            if (score!.wordMatches.length > 1) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: score!.wordMatches.map((wm) {
                  final color = wm.matched ? AppTheme.googleGreen : cs.error;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      wm.word,
                      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
