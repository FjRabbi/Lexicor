import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import 'dart:math' as math;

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
  
  // Computed dummy values for the UI
  int _cardsReviewedToday = 21;
  int _dailyGoal = 30;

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
    setState(() => _isLoading = true);
    try {
      final profile = await _repo.getUserProfile();
      setState(() {
        _profile = UserProfile.fromJson(profile);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final int streak = _profile?.streakCount ?? 0;
    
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
                  const Icon(Icons.local_fire_department, color: Colors.amber, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$streak Day Streak',
                      style: AppTypography.headingMd,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withOpacity(0.1),
                      border: Border.all(color: AppColors.cyan),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '+1.2x Multiplier',
                      style: AppTypography.labelSm.copyWith(color: AppColors.cyan),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Daily Goal Circular Gauge
            CockpitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('DAILY GOAL', style: AppTypography.labelSm.copyWith(color: AppColors.textPrimary)),
                      Text('${((_cardsReviewedToday / _dailyGoal) * 100).toInt()}% COMPLETED', 
                        style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: SizedBox(
                      width: 176,
                      height: 176,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: _GaugePainter(
                              progress: (_cardsReviewedToday / _dailyGoal).clamp(0.0, 1.0),
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$_cardsReviewedToday', style: AppTypography.displayLgMobile),
                              Text('/ $_dailyGoal CARDS', style: AppTypography.labelMd.copyWith(color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              Text('${_dailyGoal - _cardsReviewedToday} Remaining', style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Nested weekly progress calendar
                  _buildWeeklyCalendar(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Quick Metric Pills
            Row(
              children: [
                Expanded(child: MetricTile(title: 'NEW VOCAB', value: '14', delta: '+6', deltaPositive: true)),
                const SizedBox(width: 8),
                Expanded(child: MetricTile(title: 'RETENTION', value: '94.2%', delta: null)),
                const SizedBox(width: 8),
                Expanded(child: MetricTile(title: 'PRACTICE TIME', value: '18m', delta: '/25m', deltaPositive: true)),
              ],
            ),
            const SizedBox(height: 16),
            
            // Target Deck Module
            CockpitCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TARGET DECK', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                      Text('Change Deck', style: AppTypography.labelSm.copyWith(color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${widget.currentLanguage} Mastery', style: AppTypography.headingSm),
                            const SizedBox(height: 4),
                            Text('Core vocabulary and grammar for ${widget.currentLanguage}.', style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          border: Border.all(color: AppColors.primary),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '26 DUE',
                          style: AppTypography.labelSm.copyWith(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Primary Action Button
            ExecutiveButton(
              onPressed: () {},
              icon: Icons.play_arrow,
              label: "Start Today's Review",
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyCalendar() {
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    // Mock status: 0=future, 1=completed, 2=today (not complete)
    final statuses = [1, 1, 1, 2, 0, 0, 0];
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final status = statuses[index];
        return Column(
          children: [
            Text(days[index], style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: status == 1 ? AppColors.primary : (status == 2 ? Colors.transparent : const Color(0xFF172033)),
                border: Border.all(color: status == 2 ? AppColors.cyan : Colors.transparent),
                borderRadius: BorderRadius.circular(4),
              ),
              child: status == 1 
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : (status == 2 ? Center(child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.cyan, shape: BoxShape.circle))) : null),
            ),
          ],
        );
      }),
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
      ..strokeCap = StrokeCap.round;

    final Paint progressPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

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
