import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../models/language_info.dart';
import '../../models/models.dart';
import '../../repositories/repository.dart';
import '../../services/audio_service.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

class PhrasebookScreen extends StatefulWidget {
  final String currentLanguage;
  final bool showPronunciation;

  const PhrasebookScreen({
    super.key,
    required this.currentLanguage,
    required this.showPronunciation,
  });

  @override
  State<PhrasebookScreen> createState() => _PhrasebookScreenState();
}

class _PhrasebookScreenState extends State<PhrasebookScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audio = AudioService();
  final TextEditingController _captureCtrl = TextEditingController();
  final ScrollController _captureScrollCtrl = ScrollController();
  final SpeechToText _speech = SpeechToText();

  List<Sentence> _sentences = [];
  UserProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isListening = false;
  bool _speechAvailable = false;
  String _prefixBeforeMic = '';
  String _searchQuery = '';
  String _activeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _loadSentences();
  }

  @override
  void didUpdateWidget(PhrasebookScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      setState(() {
        _sentences = [];
        _isLoading = true;
      });
      _loadSentences();
    }
  }

  @override
  void dispose() {
    _captureCtrl.dispose();
    _captureScrollCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );
      if (mounted) setState(() => _speechAvailable = ok);
    } catch (_) {
      if (mounted) setState(() => _speechAvailable = false);
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    if (!_speechAvailable) {
      await _initSpeech();
    }
    if (!_speechAvailable) {
      _showSnack('Microphone speech recognition is not available on this device/browser.');
      return;
    }

    await _speech.cancel();
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    _prefixBeforeMic = _captureCtrl.text.trim();
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        final spoken = result.recognizedWords.trim();
        final combined = _prefixBeforeMic.isEmpty
            ? spoken
            : (spoken.isEmpty ? _prefixBeforeMic : '$_prefixBeforeMic $spoken');
        setState(() {
          _captureCtrl.text = combined;
          _captureCtrl.selection = TextSelection.fromPosition(
            TextPosition(offset: combined.length),
          );
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_captureScrollCtrl.hasClients) {
            _captureScrollCtrl.jumpTo(_captureScrollCtrl.position.maxScrollExtent);
          }
        });
      },
      listenOptions: SpeechListenOptions(
        localeId: 'en-US',
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 8),
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
    );
  }

  Future<void> _loadSentences() async {
    final requestedLang = widget.currentLanguage;
    if (_sentences.isEmpty) {
      setState(() => _isLoading = true);
    }
    try {
      // Phase 1: Instant load from Supabase (no waiting for Google Translate)
      final fastResults = await Future.wait([
        _repo.getFastSentences(requestedLang),
        _repo.getUserProfile(),
      ]);
      if (!mounted || widget.currentLanguage != requestedLang) return;
      final fastList = fastResults[0] as List<Sentence>;
      setState(() {
        _sentences = fastList;
        _profile = UserProfile.fromJson(fastResults[1] as Map<String, dynamic>);
        if (fastList.isNotEmpty) _isLoading = false;
      });

      // Phase 2: Background universal sync (translates any missing concepts)
      final syncedList = await _repo.getAllSentences(requestedLang);
      if (!mounted || widget.currentLanguage != requestedLang) return;
      setState(() {
        _sentences = syncedList;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack('Could not load phrases: $e');
      }
    }
  }

  Future<void> _savePhrase() async {
    final text = _captureCtrl.text.trim();
    if (text.isEmpty || _isSaving) return;

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    }

    setState(() => _isSaving = true);
    try {
      await _repo.addSmartSentence(text, widget.currentLanguage);
      _captureCtrl.clear();
      await _loadSentences();
      _showSnack('Translated & saved!');
    } catch (e) {
      final msg = e.toString().contains('DUPLICATE_SENTENCE')
          ? 'This phrase is already in your library.'
          : 'Failed to save phrase. Please try again.';
      _showSnack(msg);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editSentence(Sentence sentence) async {
    final langInfo = LanguageInfo.fromCode(widget.currentLanguage);
    final origCtrl = TextEditingController(text: sentence.targetText);
    final engCtrl = TextEditingController(text: sentence.englishText);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Phrase'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: engCtrl,
                decoration: const InputDecoration(labelText: 'English (Main)'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: origCtrl,
                textDirection: langInfo.isRtl ? TextDirection.rtl : TextDirection.ltr,
                decoration: InputDecoration(labelText: '${langInfo.name} (Translated)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && origCtrl.text.trim().isNotEmpty && engCtrl.text.trim().isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        await _repo.updateSentence(
          sentence.id,
          origCtrl.text,
          engCtrl.text,
          currentLanguage: widget.currentLanguage,
        );
        await _loadSentences();
        _showSnack('Updated across all languages!');
      } catch (e) {
        if (mounted) setState(() => _isLoading = false);
        _showSnack('Could not update phrase: $e');
      }
    }
    origCtrl.dispose();
    engCtrl.dispose();
  }

  Future<void> _deleteSentence(Sentence sentence) async {
    try {
      await _repo.deleteSentence(sentence.id);
      await _loadSentences();
      _showSnack('Deleted across all languages');
    } catch (e) {
      _showSnack('Could not delete phrase: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  String _statusFor(Sentence s) {
    if (s.intervalDays > 21 || s.repetitions > 5) return 'mastered';
    if (s.repetitions > 0) return 'learning';
    return 'new';
  }

  List<Sentence> get _filtered {
    return _sentences.where((s) {
      final st = _statusFor(s);
      if (_activeFilter == 'mastered' && st != 'mastered') return false;
      if (_activeFilter == 'learning' && st == 'mastered') return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return s.targetText.toLowerCase().contains(q) ||
            s.englishText.toLowerCase().contains(q) ||
            s.phonetics.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final langInfo = LanguageInfo.fromCode(widget.currentLanguage);
    final items = _filtered;

    final masteredCount = _sentences.where((s) => _statusFor(s) == 'mastered').length;
    final streak = _profile?.streakCount ?? 0;
    final today = _profile?.effectiveCardsReviewedToday ?? 0;
    final goal = _profile?.dailyGoal ?? 20;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: RefreshIndicator(
          onRefresh: _loadSentences,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              // Compact KPI Summary Row (Progress moved into Dashboard / Home)
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 600 ? 4 : 2;
                  final tileW = (constraints.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _KpiTile(
                        width: tileW,
                        label: 'Streak',
                        value: streak == 1 ? '1 day' : '$streak days',
                        icon: Icons.local_fire_department_outlined,
                        color: AppTheme.googleAmber,
                      ),
                      _KpiTile(
                        width: tileW,
                        label: 'Today',
                        value: '$today / $goal',
                        icon: Icons.flag_outlined,
                        color: cs.primary,
                      ),
                      _KpiTile(
                        width: tileW,
                        label: 'Saved',
                        value: '${_sentences.length}',
                        icon: Icons.translate,
                        color: cs.primary,
                      ),
                      _KpiTile(
                        width: tileW,
                        label: 'Mastered',
                        value: '$masteredCount',
                        icon: Icons.check_circle_outline,
                        color: AppTheme.googleGreen,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Quick Capture Bar (Text + Mic)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add phrase',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _captureCtrl,
                              scrollController: _captureScrollCtrl,
                              minLines: 1,
                              maxLines: 5,
                              maxLength: 500,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              decoration: const InputDecoration(
                                hintText: 'Type a phrase, or tap the mic to speak in English...',
                                counterText: '',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            onPressed: _toggleMic,
                            tooltip: _isListening ? 'Stop listening' : 'Speak to add',
                            style: IconButton.styleFrom(
                              backgroundColor: _isListening ? cs.primary.withValues(alpha: 0.12) : null,
                              side: BorderSide(color: _isListening ? cs.primary : cs.outline),
                              fixedSize: const Size(44, 44),
                            ),
                            icon: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              color: _isListening ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _isSaving ? null : _savePhrase,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Add', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      if (_isListening) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.graphic_eq, size: 16, color: cs.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Listening... speak now',
                              style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Search & Filter Row
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width >= 640 ? 320 : double.infinity,
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: const InputDecoration(
                        hintText: 'Search phrases...',
                        prefixIcon: Icon(Icons.search, size: 20),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  _FilterChipPill(
                    label: 'All (${_sentences.length})',
                    active: _activeFilter == 'all',
                    onTap: () => setState(() => _activeFilter = 'all'),
                  ),
                  _FilterChipPill(
                    label: 'Learning',
                    active: _activeFilter == 'learning',
                    onTap: () => setState(() => _activeFilter = 'learning'),
                  ),
                  _FilterChipPill(
                    label: 'Mastered',
                    active: _activeFilter == 'mastered',
                    onTap: () => setState(() => _activeFilter = 'mastered'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Cards List
              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Syncing ${langInfo.name} phrases...',
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              else if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                    child: Column(
                      children: [
                        Icon(Icons.translate, size: 40, color: cs.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(
                          _sentences.isEmpty
                              ? 'Your phrasebook is empty'
                              : 'No phrases match your search',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Type or speak a sentence above to translate and save it across all languages.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...items.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TwoSegmentPhraseCard(
                        sentence: s,
                        langInfo: langInfo,
                        status: _statusFor(s),
                        showPronunciation: widget.showPronunciation,
                        onSpeakEnglish: () => _audio.speak(s.englishText, 'en'),
                        onSpeakTarget: () => _audio.speak(s.targetText, langInfo.code),
                        onCopyEnglish: () {
                          Clipboard.setData(ClipboardData(text: s.englishText));
                          _showSnack('Copied English text');
                        },
                        onCopyTarget: (pron) {
                          final combined = pron.isNotEmpty
                              ? '${s.targetText}\nPronunciation: $pron'
                              : s.targetText;
                          Clipboard.setData(ClipboardData(text: combined));
                          _showSnack('Copied translation & pronunciation!');
                        },
                        onEdit: () => _editSentence(s),
                        onDelete: () => _deleteSentence(s),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}

class _TwoSegmentPhraseCard extends StatelessWidget {
  final Sentence sentence;
  final LanguageInfo langInfo;
  final String status;
  final bool showPronunciation;
  final VoidCallback onSpeakEnglish;
  final VoidCallback onSpeakTarget;
  final VoidCallback onCopyEnglish;
  final ValueChanged<String> onCopyTarget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TwoSegmentPhraseCard({
    required this.sentence,
    required this.langInfo,
    required this.status,
    required this.showPronunciation,
    required this.onSpeakEnglish,
    required this.onSpeakTarget,
    required this.onCopyEnglish,
    required this.onCopyTarget,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    final pronText = sentence.phonetics.isNotEmpty
        ? sentence.phonetics
        : TranslationService.buildEnglishPronunciation(
            sentence.targetText,
            langInfo.code,
          );

    final statusColor = status == 'mastered'
        ? AppTheme.googleGreen
        : (status == 'learning' ? AppTheme.googleAmber : cs.primary);
    final statusText = status == 'mastered'
        ? 'Mastered'
        : (status == 'learning' ? 'Learning' : 'New');

    final englishSegment = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ENGLISH • MAIN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  sentence.englishText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onCopyEnglish,
            tooltip: 'Copy English text',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.copy_outlined, color: cs.onSurfaceVariant, size: 18),
          ),
          IconButton(
            onPressed: onSpeakEnglish,
            tooltip: 'Listen in English',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.volume_up_outlined, color: cs.onSurfaceVariant, size: 22),
          ),
        ],
      ),
    );

    final targetSegment = Container(
      color: cs.primary.withValues(alpha: 0.04),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${langInfo.name.toUpperCase()} • TRANSLATED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    sentence.targetText,
                    textDirection: langInfo.isRtl ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                if (showPronunciation) ...[
                  const SizedBox(height: 6),
                  SelectableText.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Pronunciation: ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                        TextSpan(
                          text: pronText,
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => onCopyTarget(pronText),
            tooltip: 'Copy translation & pronunciation',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.copy_outlined, color: cs.primary, size: 18),
          ),
          IconButton.filledTonal(
            onPressed: onSpeakTarget,
            tooltip: 'Listen in ${langInfo.name}',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.volume_up, color: cs.primary, size: 20),
          ),
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (isWide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: englishSegment),
                  VerticalDivider(width: 1, color: cs.outlineVariant),
                  Expanded(child: targetSegment),
                ],
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                englishSegment,
                Divider(height: 1, color: cs.outlineVariant),
                targetSegment,
              ],
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: cs.onSurfaceVariant,
                  ),
                  child: const Text('Edit', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: cs.error,
                  ),
                  child: const Text('Delete', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: active,
      onSelected: (_) => onTap(),
      selectedColor: cs.secondary,
      labelStyle: TextStyle(
        color: active ? cs.onSecondary : cs.onSurfaceVariant,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide(color: active ? cs.primary : cs.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiTile({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
