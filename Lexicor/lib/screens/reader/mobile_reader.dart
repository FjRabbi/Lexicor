import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';

class MobileReader extends StatefulWidget {
  final String currentLanguage;

  const MobileReader({super.key, required this.currentLanguage});

  @override
  State<MobileReader> createState() => _MobileReaderState();
}

class _MobileReaderState extends State<MobileReader> {
  final TextEditingController _urlController = TextEditingController();
  final Repository _repo = Repository();

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _saveTerm(String term) async {
    try {
      final island = await _repo.getOrCreateDefaultIsland(widget.currentLanguage);
      await _repo.addSentence(island.id, term, 'Saved from Reader', '');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Saved "$term" to SRS queue!'),
          backgroundColor: AppColors.primary,
        ));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSourceIngestionCard(),
            const SizedBox(height: 16),
            _buildVideoPlayerCard(),
            const SizedBox(height: 16),
            _buildInteractiveTranscriptCard(),
            const SizedBox(height: 16),
            _buildExtractedVocabularyDrawer(),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceIngestionCard() {
    return CockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'IMPORT COMPREHENSION SOURCE',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'YouTube & Mediathek',
                  style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.play_circle_fill, color: Colors.red[600]),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    style: AppTypography.bodyMd,
                    decoration: InputDecoration(
                      hintText: 'Paste video URL...',
                      hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.textSecondary),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                  onPressed: _urlController.clear,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ExecutiveButton(
            onPressed: () {},
            label: 'Parse Video & Extract Vocabulary',
            icon: Icons.auto_awesome,
            isPrimary: true,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildMetaBadge('24m 15s', Icons.schedule)),
              const SizedBox(width: 8),
              Expanded(child: _buildMetaBadge('German B2/C1', Icons.verified)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildMetaBadge('18 New Terms', Icons.psychology)),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bolt, size: 16, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        'Audio Cached',
                        style: AppTypography.labelXs.copyWith(color: AppColors.primary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaBadge(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayerCard() {
    return CockpitCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: const Color(0xFF111111),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.cyanMuted.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.cyanMuted),
                          ),
                          child: Text(
                            'AUDIO SYNCED',
                            style: AppTypography.labelXs.copyWith(color: AppColors.cyanMuted),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceHighest,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '1080p Stream HD',
                            style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        // Play full audio mock
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow, color: Colors.white),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 48,
                    left: 16,
                    right: 16,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTypography.bodyMd.copyWith(color: Colors.white),
                            children: [
                              const TextSpan(text: 'Die '),
                              TextSpan(
                                text: 'Wirtschaft',
                                style: AppTypography.bodyMd.copyWith(color: Colors.cyan, fontWeight: FontWeight.bold),
                              ),
                              const TextSpan(text: ' wächst weiter.'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 40,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black87, Colors.transparent],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          LinearProgressIndicator(
                            value: 0.36,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                            minHeight: 2,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.pause, color: Colors.white, size: 16),
                                const SizedBox(width: 8),
                                Text('08:42 / 24:15', style: AppTypography.labelXs.copyWith(color: Colors.white)),
                                const Spacer(),
                                Text('DE • 1.0x', style: AppTypography.labelXs.copyWith(color: Colors.white)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Handelsblatt Inside: Die Wirtschaft 2024',
                  style: AppTypography.h3,
                ),
                const SizedBox(height: 4),
                Text(
                  'Published Oct 24 • Handelsblatt',
                  style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveTranscriptCard() {
    return CockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.subtitles, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Interactive Transcript',
                  style: AppTypography.h3,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Auto-Scroll ON',
                  style: AppTypography.labelXs.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTranscriptSegment(
            timestamp: '08:40',
            speaker: 'Speaker 1',
            text: 'Das ist ein wichtiges Thema.',
            isActive: false,
          ),
          const SizedBox(height: 12),
          _buildTranscriptSegment(
            timestamp: '08:42',
            speaker: 'Speaker 2',
            text: 'Die Wirtschaft wächst weiter.',
            isActive: true,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Text('💡'),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tap any highlighted term to view translation and save it.',
                    style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptSegment({
    required String timestamp,
    required String speaker,
    required String text,
    required bool isActive,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isActive ? Border.all(color: AppColors.primary, width: 2) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isActive)
            Container(
              width: 4,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
              ),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(isActive ? 10.0 : 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(isActive ? Icons.volume_up : Icons.timer, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(timestamp, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(width: 8),
                      Text(speaker, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
                      if (isActive) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Active Playhead',
                            style: AppTypography.labelXs.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isActive)
                    RichText(
                      text: TextSpan(
                        style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        children: [
                          const TextSpan(text: 'Die '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('Wirtschaft', style: AppTypography.bodyMd.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const TextSpan(text: ' wächst weiter.'),
                        ],
                      ),
                    )
                  else
                    Wrap(
                      spacing: 4,
                      children: [
                        Text('Das', style: AppTypography.bodyMd),
                        Text('ist', style: AppTypography.bodyMd),
                        Text('ein', style: AppTypography.bodyMd),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: Text('wichtiges', style: AppTypography.bodyMd.copyWith(color: AppColors.primary)),
                        ),
                        Text('Thema.', style: AppTypography.bodyMd),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtractedVocabularyDrawer() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('Extracted Key Terms', style: AppTypography.h3),
              ),
              Text('4 of 18', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text('B2 Corporate Track', style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildVocabItem('Wirtschaft', 'noun (die)', '/ˈvɪʁtʃaft/', 'economy'),
          const SizedBox(height: 12),
          _buildVocabItem('wachsen', 'verb', '/ˈvaksn̩/', 'to grow'),
          const SizedBox(height: 12),
          _buildVocabItem('wichtig', 'adj', '/ˈvɪçtɪç/', 'important'),
          const SizedBox(height: 12),
          _buildVocabItem('Thema', 'noun (das)', '/ˈteːma/', 'topic, subject'),
          const SizedBox(height: 16),
          ExecutiveButton(
            onPressed: () {},
            label: 'Add All 18 Terms to Daily Spaced Repetition',
            icon: Icons.playlist_add,
            isPrimary: false,
          ),
        ],
      ),
    );
  }

  Widget _buildVocabItem(String term, String pos, String ipa, String translation) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              // Mock audio playback
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Playing audio for "$term"...'),
                backgroundColor: AppColors.primary,
                duration: const Duration(seconds: 1),
              ));
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.volume_up, size: 16, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(term, style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Text(pos, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('$ipa • $translation', style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          ExecutiveButton(
            onPressed: () { _saveTerm(term); },
            label: '+ Save',
            icon: null,
            isPrimary: true,
          ),
        ],
      ),
    );
  }
}
