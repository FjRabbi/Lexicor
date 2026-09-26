import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import '../../services/audio_service.dart';

class WebReview extends StatefulWidget {
  final String currentLanguage;

  const WebReview({super.key, required this.currentLanguage});

  @override
  State<WebReview> createState() => _WebReviewState();
}

class _WebReviewState extends State<WebReview> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audioService = AudioService();
  final Stopwatch _stopwatch = Stopwatch();
  final FocusNode _focusNode = FocusNode();
  
  List<Sentence> _sentences = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isFlipped = false;
  bool _autoPlay = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(WebReview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final sentences = await _repo.getSentencesForReview(widget.currentLanguage);
      if (mounted) {
        setState(() {
          _sentences = sentences;
          _currentIndex = 0;
          _isFlipped = false;
          _isLoading = false;
        });
        _stopwatch.reset();
        _stopwatch.start();
        _focusNode.requestFocus();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleReview(bool isEasy) {
    if (_currentIndex >= _sentences.length) return;
    
    final sentence = _sentences[_currentIndex];
    
    // Log the review to the repository (SM-2 logic)
    _repo.logReview(
      sentence.id, 
      isEasy, 
      sentence.repetitions, 
      sentence.easeFactor, 
      sentence.intervalDays
    );
    
    setState(() {
      _currentIndex++;
      _isFlipped = false;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        setState(() {
          _isFlipped = !_isFlipped;
        });
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _handleReview(false);
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _handleReview(true);
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.keyA) {
        if (_currentIndex < _sentences.length) {
          _audioService.playAudio(_sentences[_currentIndex].translatedText);
        }
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _buildShortcutKey(String key, String action) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            key,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          action,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_sentences.isEmpty || _currentIndex >= _sentences.length) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('All caught up!', style: AppTypography.headlineMedium.copyWith(color: Colors.white)),
              const SizedBox(height: 16),
              ExecutiveButton(
                label: 'Back to Dashboard',
                onPressed: () => Navigator.of(context).pop(),
                isSecondary: true,
              )
            ],
          ),
        ),
      );
    }

    final sentence = _sentences[_currentIndex];
    final progress = (_currentIndex / _sentences.length);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        autofocus: true,
        child: Column(
          children: [
            // Session HUD Toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
                color: AppColors.surface,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        '$_currentIndex / ${_sentences.length} Cards Completed',
                        style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${_sentences.length - _currentIndex} Remaining',
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        width: 120,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 120 * progress,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      StatusPill(
                        status: '92.4%',
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '${_stopwatch.elapsed.inMinutes}m ${_stopwatch.elapsed.inSeconds % 60}s',
                        style: AppTypography.labelLarge,
                      ),
                      const SizedBox(width: 16),
                      Row(
                        children: [
                          Switch(
                            value: _autoPlay,
                            onChanged: (val) => setState(() => _autoPlay = val),
                            activeThumbColor: AppColors.primary,
                          ),
                          Text('Auto-play', style: AppTypography.bodySmall),
                        ],
                      ),
                      const SizedBox(width: 16),
                      ExecutiveButton(
                        label: 'Pause / End Session',
                        onPressed: () {},
                        isSecondary: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Centered Flashcard
                      Container(
                        constraints: const BoxConstraints(minHeight: 460),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${widget.currentLanguage.toUpperCase()} MASTERY',
                                  style: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
                                ),
                                StatusPill(
                                  status: 'Review Due',
                                  color: Colors.cyan,
                                  isOutlined: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 48),
                            Text(
                              sentence.translatedText,
                              style: AppTypography.headlineXl.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '[IPA pronunciation]',
                              style: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 24),
                            CockpitCard(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'Usage sentence with cyan highlighted keyword',
                                  style: AppTypography.bodyLarge,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            IconButton(
                              onPressed: () => _audioService.playAudio(sentence.translatedText),
                              icon: const Icon(Icons.volume_up, color: Colors.cyan),
                            ),
                            
                            if (_isFlipped) ...[
                              const SizedBox(height: 32),
                              const Divider(color: AppColors.border),
                              const SizedBox(height: 32),
                              Row(
                                children: [
                                  Text(
                                    'DEFINITION',
                                    style: AppTypography.labelMedium.copyWith(color: AppColors.primaryLight),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text('Noun', style: AppTypography.labelSmall),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  sentence.originalText,
                                  style: AppTypography.bodyLarge.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Collocations and additional nuances...',
                                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Bottom Keyboard Shortcut Bar
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildShortcutKey('SPACE', 'Flip Card'),
                            _buildShortcutKey('←', 'Struggled (Repeat in 10m)'),
                            _buildShortcutKey('→', 'Mastered (Interval: 4d)'),
                            _buildShortcutKey('A', 'Audio Replay'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
