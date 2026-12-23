import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/audio_service.dart';
import '../theme/app_theme.dart';
import 'lexicor_logo.dart';

/// Opens the interactive beginner guide dialog.
/// Returns `true` when the user finishes or dismisses the guide.
Future<void> showInteractiveGuide(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const InteractiveGuideDialog(),
  );
}

class InteractiveGuideDialog extends StatefulWidget {
  const InteractiveGuideDialog({super.key});

  @override
  State<InteractiveGuideDialog> createState() => _InteractiveGuideDialogState();
}

class _InteractiveGuideDialogState extends State<InteractiveGuideDialog> {
  final AudioService _audio = AudioService();
  int _step = 0;

  // Step 2 interactive state (capture demo)
  String _demoPhrase = 'My name is Khan';

  // Step 3 interactive state (live language switch + audio + copy)
  String _demoLang = 'zh';
  bool _copiedDemo = false;

  // Step 4 interactive state (mini flashcard)
  bool _demoFlipped = false;
  bool _demoRated = false;

  static const int _totalSteps = 5;

  static const Map<String, Map<String, String>> _demoTranslations = {
    'zh': {
      'name': 'Mandarin',
      'text': '我叫Khan。',
      'pron': 'Wǒ jiào Khan.',
      'rtl': 'false',
    },
    'ar': {
      'name': 'Arabic',
      'text': 'اسمي خان',
      'pron': 'Ismee Khan',
      'rtl': 'true',
    },
    'nl': {
      'name': 'Dutch',
      'text': 'Mijn naam is Khan.',
      'pron': 'Meyen nahm is Khan.',
      'rtl': 'false',
    },
    'de': {
      'name': 'German',
      'text': 'Ich heiße Khan.',
      'pron': 'Ikh heye-seh Khan.',
      'rtl': 'false',
    },
  };

  void _next() {
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final screenW = MediaQuery.sizeOf(context).width;
    final isCompact = screenW < 520;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 24,
        vertical: isCompact ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top bar: Step counter + Skip
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.secondary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Step ${_step + 1} of $_totalSteps',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.onSecondary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      _step == _totalSteps - 1 ? 'Close' : 'Skip',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_step + 1) / _totalSteps,
                  minHeight: 4,
                ),
              ),
            ),

            // Step content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStepBody(cs),
                  ),
                ),
              ),
            ),

            // Footer navigation
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              child: Row(
                children: [
                  // Step dots
                  Row(
                    children: List.generate(_totalSteps, (i) {
                      final active = i == _step;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active ? cs.primary : cs.outline,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: _back,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    ),
                    child: Text(
                      _step == _totalSteps - 1 ? 'Start Learning' : 'Next',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody(ColorScheme cs) {
    switch (_step) {
      case 0:
        return _buildWelcomeStep(cs);
      case 1:
        return _buildCaptureStep(cs);
      case 2:
        return _buildLanguageAudioStep(cs);
      case 3:
        return _buildPracticeStep(cs);
      default:
        return _buildSyncProfileStep(cs);
    }
  }

  // STEP 1: Welcome
  Widget _buildWelcomeStep(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        const LexicorLogo(size: 68),
        const SizedBox(height: 18),
        const Text(
          'Welcome to Lexicor!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          'Your universal phrasebook for learning any language. Save a sentence once—Lexicor translates it naturally, adds pronunciation, reads it aloud, and helps you remember it.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 22),
        _InfoRow(
          icon: Icons.translate,
          title: 'Dashboard / Home',
          subtitle: 'Add phrases by typing or speaking, search, listen, and copy.',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.style_outlined,
          title: 'Practice',
          subtitle: 'Review smart flashcards timed to boost long-term memory.',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.person_outline,
          title: 'Profile',
          subtitle: 'Set your name, photo, daily target, dark mode, and replay this guide.',
        ),
      ],
    );
  }

  // STEP 2: Interactive Add via Text or Mic
  Widget _buildCaptureStep(ColorScheme cs) {
    const samples = [
      'My name is Khan',
      'Where is the train station?',
      'Good morning, how are you?',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. Add Any Phrase — Text or Voice',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'On your Dashboard, type a word or full sentence in English OR your target language—or tap the Mic button to dictate naturally. Names (like "Khan") are preserved automatically.',
          style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 16),

        Text(
          'Try tapping a sample phrase:',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.primary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: samples.map((s) {
            final selected = _demoPhrase == s;
            return ChoiceChip(
              label: Text(s, style: const TextStyle(fontSize: 12)),
              selected: selected,
              onSelected: (_) => setState(() => _demoPhrase = s),
              selectedColor: cs.secondary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Interactive mock capture bar
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Text(_demoPhrase, style: const TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cs.primary),
                  color: cs.primary.withValues(alpha: 0.1),
                ),
                child: Icon(Icons.mic, size: 18, color: cs.primary),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Add',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Tip: Tap the mic button again to append more words to a long sentence—nothing you already said gets lost!',
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  // STEP 3: Interactive Language Switch + Pronunciation + Real Audio + Copy
  Widget _buildLanguageAudioStep(ColorScheme cs) {
    final active = _demoTranslations[_demoLang]!;
    final isRtl = active['rtl'] == 'true';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '2. Switch Languages, Listen & Copy',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Switch the language dropdown at the top anytime—your entire library automatically translates with English-readable pronunciation. Try switching below and tap the speaker!',
          style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 14),

        // Interactive language switcher pills
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _demoTranslations.entries.map((entry) {
            final selected = _demoLang == entry.key;
            return ChoiceChip(
              label: Text(entry.value['name']!, style: const TextStyle(fontSize: 12)),
              selected: selected,
              onSelected: (_) => setState(() {
                _demoLang = entry.key;
                _copiedDemo = false;
              }),
              selectedColor: cs.secondary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Interactive Two-Segment Card
        Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // English Segment
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ENGLISH • MAIN',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                          ),
                          SizedBox(height: 4),
                          Text('My name is Khan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _audio.speak('My name is Khan', 'en'),
                      tooltip: 'Listen in English',
                      icon: Icon(Icons.volume_up_outlined, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),

              // Translated Segment
              Container(
                color: cs.primary.withValues(alpha: 0.05),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${active['name']!.toUpperCase()} • TRANSLATED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            child: Text(
                              active['text']!,
                              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pronunciation: ${active['pron']!}',
                            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: '${active['text']!}\nPronunciation: ${active['pron']!}'),
                        );
                        setState(() => _copiedDemo = true);
                      },
                      tooltip: 'Copy translation & pronunciation',
                      icon: Icon(
                        _copiedDemo ? Icons.check : Icons.copy_outlined,
                        size: 18,
                        color: _copiedDemo ? AppTheme.googleGreen : cs.primary,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => _audio.speak(active['text']!, _demoLang),
                      tooltip: 'Listen in ${active['name']!}',
                      icon: Icon(Icons.volume_up, size: 20, color: cs.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_copiedDemo) ...[
          const SizedBox(height: 8),
          const Text(
            'Copied both translation and pronunciation to your clipboard!',
            style: TextStyle(fontSize: 12, color: AppTheme.googleGreen, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }

  // STEP 4: Interactive Practice Flashcard
  Widget _buildPracticeStep(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '3. Master Phrases in Practice Mode',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Open the Practice tab each day to review due cards. Try flipping this mini flashcard right now:',
          style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 16),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outline),
          ),
          child: Column(
            children: [
              const Text('我叫Khan。', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Wǒ jiào Khan.', style: TextStyle(fontSize: 14, color: cs.primary, fontWeight: FontWeight.w500)),
              if (_demoFlipped) ...[
                const SizedBox(height: 14),
                Divider(color: cs.outlineVariant),
                const SizedBox(height: 12),
                const Text('My name is Khan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 18),
              if (_demoRated)
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: AppTheme.googleGreen, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Nice! Daily goal & streak updated.',
                      style: TextStyle(color: AppTheme.googleGreen, fontWeight: FontWeight.w600),
                    ),
                  ],
                )
              else if (!_demoFlipped)
                FilledButton(
                  onPressed: () => setState(() => _demoFlipped = true),
                  child: const Text('Show Answer'),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () => setState(() => _demoRated = true),
                      child: const Text('Practice Again'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => setState(() => _demoRated = true),
                      child: const Text('Got It ✓'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Web shortcuts: Space = flip, ← = Practice Again, → = Got It, A = replay audio.',
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  // STEP 5: Sync, Edit, Delete & Profile
  Widget _buildSyncProfileStep(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '4. Everything Syncs Automatically',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'You’re ready to use Lexicor like a pro! Here are the final power tips:',
          style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 16),
        _InfoRow(
          icon: Icons.edit_outlined,
          title: 'Edit & Delete Sync Everywhere',
          subtitle: 'Editing or deleting a phrase updates every language automatically—never twice.',
        ),
        const SizedBox(height: 12),
        _InfoRow(
          icon: Icons.person_outline,
          title: 'Personalize Your Profile',
          subtitle: 'Set your name, upload a profile picture, adjust your daily goal, and toggle Dark Mode.',
        ),
        const SizedBox(height: 12),
        _InfoRow(
          icon: Icons.help_outline,
          title: 'Need a Refresher Later?',
          subtitle: 'You can reopen this Interactive Guide anytime from Profile → Settings.',
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: cs.secondary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: cs.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }
}
