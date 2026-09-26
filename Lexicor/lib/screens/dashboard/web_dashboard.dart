import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import '../review/web_review.dart';

class WebDashboard extends StatefulWidget {
  final String currentLanguage;

  const WebDashboard({super.key, required this.currentLanguage});

  @override
  State<WebDashboard> createState() => _WebDashboardState();
}

class _WebDashboardState extends State<WebDashboard> {
  final SupabaseRepository _repo = SupabaseRepository();
  UserProfile? _profile;
  bool _isLoading = true;

  int _totalVocab = 0;
  int _dueForReview = 0;
  int _mastered = 0;
  List<Sentence> _sentences = [];
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(WebDashboard oldWidget) {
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
        _sentences = sentences;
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
    final String retentionStr = _totalVocab > 0 
        ? '${(_mastered / _totalVocab * 100).toStringAsFixed(1)}%' 
        : '0.0%';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tier 1: Metric Cards
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 48) / 4;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _buildMetricCard(
                      width: cardWidth,
                      title: 'Current Streak',
                      value: '$streak',
                      unit: 'DAYS',
                      subtitle: 'Keep it up!',
                      icon: Icons.local_fire_department,
                      tint: Colors.amber,
                    ),
                    _buildMetricCard(
                      width: cardWidth,
                      title: 'Due for Review',
                      value: '$_dueForReview',
                      unit: 'ITEMS',
                      subtitle: 'Target Practice',
                      icon: Icons.layers,
                      tint: AppColors.primary,
                    ),
                    _buildMetricCard(
                      width: cardWidth,
                      title: 'Mastered',
                      value: retentionStr,
                      unit: '$_mastered / $_totalVocab',
                      subtitle: 'Vocabulary',
                      icon: Icons.pie_chart,
                      tint: AppColors.success,
                    ),
                    _buildMetricCard(
                      width: cardWidth,
                      title: 'Total Vocabulary',
                      value: '$_totalVocab',
                      unit: 'WORDS',
                      subtitle: 'In your library',
                      icon: Icons.book,
                      tint: AppColors.cyan,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            
            // Tier 2: Hero CTA & Heatmap
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 7,
                  child: CockpitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ready for your daily practice?', style: AppTypography.headingXl),
                        const SizedBox(height: 8),
                        Text('Your review queue is optimized based on your recent performance. You have 12 items that need extra attention today.', style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            _buildInlineStat('Next Window', '2h 44m'),
                            const SizedBox(width: 24),
                            _buildInlineStat('Struggling', '12 Words'),
                            const SizedBox(width: 24),
                            _buildInlineStat('Multiplier', '2.4x'),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            ExecutiveButton(
                              expanded: false,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => WebReview(currentLanguage: widget.currentLanguage),
                                  ),
                                );
                              },
                              icon: Icons.play_arrow,
                              label: "Start Today's Review",
                            ),
                            const SizedBox(width: 16),
                            OutlinedButton(
                              onPressed: () {},
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              ),
                              child: Text('Filter Topics', style: AppTypography.labelMd.copyWith(color: AppColors.textPrimary)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              Text('Pro tip: Use ', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                              _buildKbd('Space'),
                              Text(' to reveal and ', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                              _buildKbd('←'),
                              Text(' / ', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                              _buildKbd('→'),
                              Text(' to score.', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 5,
                  child: CockpitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('16-Week Activity', style: AppTypography.headingSm),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 120,
                          child: CustomPaint(
                            painter: _HeatmapPainter(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runSpacing: 8,
                          spacing: 8,
                          children: [
                            Text('892 Total Reviews', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                            Text('Daily Average 1.8s', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                            Text('Recovery Rate 91.2%', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Tier 3: Queue Breakdown & Table
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: CockpitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Queue Breakdown', style: AppTypography.headingSm),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(flex: 48, child: Container(height: 8, color: AppColors.primary)),
                            Expanded(flex: 28, child: Container(height: 8, color: AppColors.cyan)),
                            Expanded(flex: 15, child: Container(height: 8, color: AppColors.error)),
                            Expanded(flex: 9, child: Container(height: 8, color: AppColors.onSurfaceVariant)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildBreakdownRow('Core Vocab', '48%', AppColors.primary),
                        const SizedBox(height: 12),
                        _buildBreakdownRow('Sentence Structure', '28%', AppColors.cyan),
                        const SizedBox(height: 12),
                        _buildBreakdownRow('Struggling Verbs', '15%', AppColors.error),
                        const SizedBox(height: 12),
                        _buildBreakdownRow('Listening Drills', '9%', AppColors.onSurfaceVariant),
                        const SizedBox(height: 24),
                        const Divider(color: AppColors.border),
                        const SizedBox(height: 12),
                        Text('Batch Size: 25', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 8,
                  child: CockpitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Priority Review Queue', style: AppTypography.headingSm),
                        const SizedBox(height: 16),
                        Table(
                          columnWidths: const {
                            0: FlexColumnWidth(2),
                            1: FlexColumnWidth(2),
                            2: FlexColumnWidth(1),
                            3: IntrinsicColumnWidth(),
                          },
                          children: [
                            TableRow(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Text('WORD', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Text('TRANSLATION', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Text('STATUS', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                                ),
                                const SizedBox.shrink(),
                              ],
                            ),
                            if (_sentences.isEmpty)
                              TableRow(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                                    child: Text('No sentences added yet', style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
                                  ),
                                  const SizedBox.shrink(),
                                  const SizedBox.shrink(),
                                  const SizedBox.shrink(),
                                ],
                              ),
                            ..._sentences.take(5).map((s) {
                              final isDue = s.nextReviewDate == null || s.nextReviewDate!.isBefore(DateTime.now());
                              final statusLabel = isDue ? 'Due' : (s.intervalDays > 21 ? 'Mastered' : 'Learning');
                              final statusColor = isDue ? 'primary' : (s.intervalDays > 21 ? 'success' : 'warning');
                              return _buildTableRow(s.originalText, s.translatedText, statusLabel, statusColor);
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required double width,
    required String title,
    required String value,
    required String unit,
    required String subtitle,
    required IconData icon,
    required Color tint,
  }) {
    return SizedBox(
      width: width,
      child: CockpitCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: tint, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.labelMd.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Text(value, style: AppTypography.headingLg),
                      Text(unit, style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTypography.labelSm.copyWith(color: AppColors.textPrimary)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInlineStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.labelMd),
      ],
    );
  }

  Widget _buildKbd(String text) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF172033),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: AppTypography.labelSm.copyWith(color: AppColors.textPrimary)),
    );
  }

  Widget _buildBreakdownRow(String label, String percent, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppTypography.bodySm)),
        Text(percent, style: AppTypography.labelMd),
      ],
    );
  }

  TableRow _buildTableRow(String word, String translation, String status, String statusType) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Text(word, style: AppTypography.bodySm),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Text(translation, style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: StatusPill(label: status, type: statusType),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text('Review', style: AppTypography.labelSm.copyWith(color: AppColors.primary)),
          ),
        ),
      ],
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final int cols = 16;
    final int rows = 7;
    
    final double padding = 4.0;
    final double itemWidth = (size.width - (padding * (cols - 1))) / cols;
    final double itemHeight = (size.height - (padding * (rows - 1))) / rows;
    
    final Paint paint = Paint()..style = PaintingStyle.fill;
    
    final List<Color> colors = [
      const Color(0xFF222D3E),
      const Color(0xFF1E3A8A),
      const Color(0xFF1E40AF),
      const Color(0xFF0066FF),
      const Color(0xFF0EA5E9),
    ];

    // deterministic pseudo-random distribution
    for (int col = 0; col < cols; col++) {
      for (int row = 0; row < rows; row++) {
        final double x = col * (itemWidth + padding);
        final double y = row * (itemHeight + padding);
        
        final r = (col * 3 + row * 7) % 100;
        int colorIdx = 0;
        if (r > 90) {
          colorIdx = 4;
        } else if (r > 70) {
          colorIdx = 3;
        } else if (r > 40) {
          colorIdx = 2;
        } else if (r > 20) {
          colorIdx = 1;
        }
        
        paint.color = colors[colorIdx];
        
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, itemWidth, itemHeight), const Radius.circular(2)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
