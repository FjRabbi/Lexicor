import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import 'dart:math' as math;
import '../review/mobile_review.dart';


class MobileDashboard extends StatefulWidget {
  final String currentLanguage;

  const MobileDashboard({super.key, required this.currentLanguage});

  @override
  State<MobileDashboard> createState() => _MobileDashboardState();
}

class _MobileDashboardState extends State<MobileDashboard> {
  final SupabaseRepository _repo = SupabaseRepository();
  UserProfile? _profile;
  bool _isLoading = true;
  
  final int _dailyGoal = 30;

  int _totalVocab = 0;
  int _dueForReview = 0;
  int _mastered = 0;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  @override
  void didUpdateWidget(MobileDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final profile = await _repo.getUserProfile();
      final sentences = await _repo.getAllSentences(widget.currentLanguage);
      
      final now = DateTime.now();
      int dueCount = 0;
      int masteredCount = 0;
      
      for (final s in sentences) {
        if (s.nextReviewDate == null || s.nextReviewDate!.isBefore(now)) {
          dueCount++;
        }
        if (s.intervalDays > 21 || s.repetitions > 5) {
          masteredCount++;
        }
      }

      setState(() {
        _profile = UserProfile.fromJson(profile);
        _totalVocab = sentences.length;
        _dueForReview = dueCount;
        _mastered = masteredCount;
        _isLoading = false;
      });
    } catch (e, st) {
      print('Dashboard Load Error: $e\n$st');
      setState(() {
        _isLoading = false;
        _errorMsg = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_errorMsg != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text('Error loading dashboard:\n$_errorMsg', 
            style: AppTypography.bodyLg.copyWith(color: AppColors.error),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final int streak = _profile?.streakCount ?? 0;
    final int cardsReviewed = _profile?.cardsReviewedToday ?? 0;
    final String retentionStr = _totalVocab > 0 
        ? '${(_mastered / _totalVocab * 100).toStringAsFixed(1)}%' 
        : '0.0%';
    
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Streak Indicator Card
            CockpitCard(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.local_fire_department, color: Colors.amber, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$streak Day Streak',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Peak Retention Rate',
                          style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.cyanLight.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cyanLight.withValues(alpha: 0.2)),
                    ),
                    child: Text('+1.2x Multiplier', style: AppTypography.labelSm.copyWith(color: AppColors.cyanLight, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Daily Goal Circular Gauge
            CockpitCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('DAILY GOAL', style: AppTypography.labelSm.copyWith(color: Colors.white, letterSpacing: 0.5)),
                      Text('${(cardsReviewed / _dailyGoal * 100).clamp(0, 100).toInt()}% COMPLETED', style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 176,
                    width: 176,
                    child: CustomPaint(
                      painter: _GaugePainter(progress: cardsReviewed / _dailyGoal),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$cardsReviewed', style: AppTypography.displayLgMobile.copyWith(height: 1.0)),
                            const SizedBox(height: 4),
                            Text('/ $_dailyGoal CARDS', style: AppTypography.labelMd.copyWith(color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text('${math.max(0, _dailyGoal - cardsReviewed)} Remaining', style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Weekly inline calendar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (index) {
                      // simple mock for the calendar
                      final isToday = index == 3;
                      final isPast = index < 3;
                      return Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isPast ? AppColors.primary : AppColors.surfaceHigh,
                          border: isToday ? Border.all(color: AppColors.cyan, width: 1.5) : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isPast 
                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                            : (isToday ? Center(child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.cyan, shape: BoxShape.circle))) : null),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Quick Metric Pills
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    title: 'DUE VOCAB',
                    value: '$_dueForReview',
                    delta: null,
                    deltaPositive: true,
                    subtitle: 'Review Queue',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MetricTile(
                    title: 'RETENTION',
                    value: retentionStr,
                    subtitle: 'Accuracy',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MetricTile(
                    title: 'TOTAL',
                    value: '$_totalVocab',
                    delta: null,
                    subtitle: 'Library Size',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Target Deck Module
            CockpitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TARGET DECK', style: AppTypography.labelSm.copyWith(color: AppColors.textPrimary, letterSpacing: 0.8)),
                      Row(
                        children: [
                          Text('Change Deck', style: AppTypography.labelSm.copyWith(color: AppColors.cyanMuted)),
                          const SizedBox(width: 4),
                          const Icon(Icons.swap_horiz, size: 14, color: AppColors.cyanMuted),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.menu_book, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('German - General', style: AppTypography.labelLg),
                              const SizedBox(height: 2),
                              Text(
                                'Corporate negotiations & international commerce',
                                style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '26 DUE',
                            style: AppTypography.labelSm.copyWith(color: AppColors.cyanMuted),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Primary Action Button
            ExecutiveButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => MobileReview(currentLanguage: widget.currentLanguage),
                  ),
                );
              },
              icon: Icons.play_arrow,
              label: "Start Today's Review",
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;

  _GaugePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);
    const double strokeWidth = 12.0;

    final Paint bgPaint = Paint()
      ..color = const Color(0xFF172033)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final Paint progressPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final double startAngle = -math.pi / 2;
    final double sweepAngle = 2 * math.pi * progress;

    // Draw background track
    canvas.drawArc(
      rect.deflate(strokeWidth / 2),
      startAngle,
      2 * math.pi,
      false,
      bgPaint,
    );

    // Draw progress stroke
    if (progress > 0) {
      canvas.drawArc(
        rect.deflate(strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
