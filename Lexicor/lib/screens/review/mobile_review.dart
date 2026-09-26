import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import '../../services/audio_service.dart';

class MobileReview extends StatefulWidget {
  final String currentLanguage;

  const MobileReview({super.key, required this.currentLanguage});

  @override
  State<MobileReview> createState() => _MobileReviewState();
}

class _MobileReviewState extends State<MobileReview> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audioService = AudioService();
  final Stopwatch _stopwatch = Stopwatch();
  
  List<Sentence> _sentences = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isFlipped = false;
  double _swipeOffset = 0.0;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(MobileReview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadData();
    }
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
          _swipeOffset = 0.0;
          _isLoading = false;
        });
        _stopwatch.reset();
        _stopwatch.start();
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
      _swipeOffset = 0.0;
    });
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
                expanded: false,
              ),
            ],
          ),
        ),
      );
    }

    final sentence = _sentences[_currentIndex];
    final progress = (_currentIndex / _sentences.length) * 100;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          if (Navigator.canPop(context)) ...[
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Icon(Icons.close, size: 20, color: AppColors.textSecondary),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Text(
                            '${_currentIndex + 1} / ${_sentences.length} cards • ${progress.toStringAsFixed(0)}% completed',
                            style: AppTypography.bodySmall.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(Icons.timer_outlined, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '${_stopwatch.elapsed.inMinutes}m ${_stopwatch.elapsed.inSeconds % 60}s',
                            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(width: 12),
                          Icon(Icons.pause, size: 16, color: AppColors.textSecondary),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: MediaQuery.sizeOf(context).width * (progress / 100),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Swipe Context Indicators
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.west, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('Swipe: Struggled', style: AppTypography.labelSmall),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Text('Swipe: Mastered', style: AppTypography.labelSmall),
                        const SizedBox(width: 4),
                        Icon(Icons.east, size: 14, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Master Flashcard
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isFlipped = !_isFlipped;
                    });
                  },
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _swipeOffset += details.delta.dx;
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_swipeOffset > 100) {
                      _handleReview(true); // Mastered
                    } else if (_swipeOffset < -100) {
                      _handleReview(false); // Struggled
                    } else {
                      setState(() {
                        _swipeOffset = 0.0;
                      });
                    }
                  },
                  child: Transform.translate(
                    offset: Offset(_swipeOffset, 0),
                    child: Transform.rotate(
                      angle: _swipeOffset * 0.002,
                      child: Stack(
                        children: [
                          Container(
                      constraints: const BoxConstraints(minHeight: 460),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Card Head
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  Text(
                                    '${widget.currentLanguage.toUpperCase()} MASTERY',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: AppColors.textSecondary,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '#${_currentIndex + 1} of ${_sentences.length}',
                                style: AppTypography.labelMedium.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          
                          // Card Body
                          Center(
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Vocabulary • High Frequency', // Mock metadata
                                    style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  sentence.translatedText,
                                  style: AppTypography.headlineXl.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '[phonetics placeholder]',
                                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 24),
                                CockpitCard(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Text(
                                      'Example usage of the word here.',
                                      style: AppTypography.bodyMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                IconButton(
                                  onPressed: () => _audioService.playAudio(sentence.translatedText),
                                  icon: const Icon(Icons.volume_up, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                          
                          if (_isFlipped) ...[
                            const SizedBox(height: 24),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLow,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ENGLISH TRANSLATION',
                                    style: AppTypography.labelSmall.copyWith(color: AppColors.primaryLight),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    sentence.originalText,
                                    style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Translation details and nuances...',
                                    style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          
                          const Spacer(),
                          
                          // Card Footer
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.touch_app, size: 16, color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Text('Tap card to flip', style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Positioned.fill(
                            child: Opacity(
                              opacity: (_swipeOffset / 150).clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Opacity(
                              opacity: (-_swipeOffset / 150).clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

