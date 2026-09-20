import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';

class WebReader extends StatefulWidget {
  final String currentLanguage;

  const WebReader({super.key, required this.currentLanguage});

  @override
  State<WebReader> createState() => _WebReaderState();
}

class _WebReaderState extends State<WebReader> {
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
      await _repo.addSentence(island.id, term, 'Saved from Web Reader', '');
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
      body: Column(
        children: [
          _buildTopContextBar(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: _buildLeftColumn(),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 5,
                    child: _buildRightColumn(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopContextBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Comprehension Engine • Immersive Input Lab', style: AppTypography.h3),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text('Model: Whisper-v3 Large', style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Text('Real-Time Sync', style: AppTypography.labelXs.copyWith(color: Colors.green)),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftColumn() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildWebVideoPlayer(),
          const SizedBox(height: 24),
          _buildWebSourceIngestion(),
        ],
      ),
    );
  }

  Widget _buildRightColumn() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildWebInteractiveTranscript(),
          const SizedBox(height: 24),
          _buildWebExtractedKeyTerms(),
        ],
      ),
    );
  }

  Widget _buildWebVideoPlayer() {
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
                            color: Colors.cyan.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.cyan),
                          ),
                          child: Text('AUDIO SYNCED', style: AppTypography.labelXs.copyWith(color: Colors.cyan)),
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.white, size: 32),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                            minHeight: 4,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.pause, color: Colors.white, size: 24),
                              const SizedBox(width: 16),
                              const Icon(Icons.replay_10, color: Colors.white, size: 24),
                              const SizedBox(width: 16),
                              Text('08:42 / 24:15', style: AppTypography.bodySm.copyWith(color: Colors.white)),
                              const SizedBox(width: 16),
                              const Icon(Icons.volume_up, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Slider(
                                  value: 0.8,
                                  onChanged: (v) {},
                                  activeColor: AppColors.primary,
                                  inactiveColor: Colors.white24,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text('1080p', style: AppTypography.labelXs.copyWith(color: Colors.white)),
                              ),
                              const SizedBox(width: 16),
                              Text('1.0x', style: AppTypography.bodySm.copyWith(color: Colors.white)),
                              const SizedBox(width: 16),
                              const Icon(Icons.closed_caption, color: Colors.white, size: 24),
                              const SizedBox(width: 16),
                              const Icon(Icons.fullscreen, color: Colors.white, size: 24),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebSourceIngestion() {
    return CockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Source Ingestion & Processing', style: AppTypography.h3),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.link, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _urlController,
                          style: AppTypography.bodyMd,
                          decoration: InputDecoration(
                            hintText: 'Enter YouTube or media URL...',
                            hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.textSecondary),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              ExecutiveButton(
                onPressed: () {},
                label: 'Parse Video',
                icon: Icons.auto_awesome,
                isPrimary: true,
              ),
              const SizedBox(width: 12),
              ExecutiveButton(
                onPressed: () {},
                label: 'Re-analyze Audio',
                icon: Icons.refresh,
                isPrimary: false,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildWebBadge('Duration: 24m 15s', Icons.schedule),
              const SizedBox(width: 12),
              _buildWebBadge('Level: German B2/C1', Icons.verified),
              const SizedBox(width: 12),
              _buildWebBadge('Terms: 18 New', Icons.psychology),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebBadge(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(text, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildWebInteractiveTranscript() {
    return CockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.subtitles, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Interactive Transcript', style: AppTypography.h3),
              ),
              Container(
                width: 200,
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        style: AppTypography.bodySm,
                        decoration: InputDecoration(
                          hintText: 'Search...',
                          hintStyle: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Text('Auto-Scroll ON', style: AppTypography.labelXs.copyWith(color: AppColors.primary)),
                    const SizedBox(width: 4),
                    const Icon(Icons.check_circle, size: 14, color: AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildWebTranscriptSegment(
            timestamp: '08:40',
            speaker: 'Speaker 1',
            isActive: false,
          ),
          const SizedBox(height: 12),
          _buildWebTranscriptSegment(
            timestamp: '08:42',
            speaker: 'Speaker 2',
            isActive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildWebTranscriptSegment({
    required String timestamp,
    required String speaker,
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
              height: 64,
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
              padding: EdgeInsets.all(isActive ? 14.0 : 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(isActive ? Icons.volume_up : Icons.timer, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(timestamp, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(width: 12),
                      Text(speaker, style: AppTypography.labelXs.copyWith(color: AppColors.textSecondary)),
                      if (isActive) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Active Playhead',
                            style: AppTypography.labelXs.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isActive)
                    RichText(
                      text: TextSpan(
                        style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        children: [
                          const TextSpan(text: 'Die '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('Wirtschaft', style: AppTypography.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const TextSpan(text: ' wächst weiter.'),
                        ],
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      children: [
                        Text('Das', style: AppTypography.bodyLg),
                        Text('ist', style: AppTypography.bodyLg),
                        Text('ein', style: AppTypography.bodyLg),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: Text('wichtiges', style: AppTypography.bodyLg.copyWith(color: AppColors.primary)),
                        ),
                        Text('Thema.', style: AppTypography.bodyLg),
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

  Widget _buildWebExtractedKeyTerms() {
    return CockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Extracted Key Terms Deck', style: AppTypography.h3)),
              const SizedBox(width: 16),
              ExecutiveButton(
                onPressed: () {},
                label: 'Export all to Anki / Lexicor Core',
                icon: Icons.ios_share,
                isPrimary: false,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildWebVocabCard('Wirtschaft', 'noun (die)', '/ˈvɪʁtʃaft/', 'economy'),
          const SizedBox(height: 12),
          _buildWebVocabCard('wachsen', 'verb', '/ˈvaksn̩/', 'to grow'),
          const SizedBox(height: 12),
          _buildWebVocabCard('wichtig', 'adj', '/ˈvɪçtɪç/', 'important'),
          const SizedBox(height: 12),
          _buildWebVocabCard('Thema', 'noun (das)', '/ˈteːma/', 'topic, subject'),
        ],
      ),
    );
  }

  Widget _buildWebVocabCard(String term, String pos, String ipa, String translation) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.volume_up, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(term, style: AppTypography.h3),
                    const SizedBox(width: 12),
                    Text(pos, style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('$ipa • $translation', style: AppTypography.bodyMd.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          ExecutiveButton(
            onPressed: () { _saveTerm(term); },
            label: '+ Save to Deck',
            icon: null,
            isPrimary: true,
          ),
        ],
      ),
    );
  }
}
