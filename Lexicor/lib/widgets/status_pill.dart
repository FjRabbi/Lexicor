import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Status badge for sentence/card states.
///
/// Renders a compact pill with tinted background and colored text
/// for "Mastered", "Learning", "Needs Review", and "New" states.
enum SentenceStatus { mastered, learning, needsReview, newCard }

class StatusPill extends StatelessWidget {
  final SentenceStatus status;
  final String? label;
  final Color? color;
  final bool? isOutlined;

  StatusPill({
    super.key,
    dynamic status,
    dynamic type,
    this.label,
    this.color,
    this.isOutlined,
  }) : status = _parseStatus(status ?? type);

  static SentenceStatus _parseStatus(dynamic val) {
    if (val is SentenceStatus) return val;
    if (val is String) {
      final s = val.toLowerCase().replaceAll(' ', '');
      if (s.contains('master')) return SentenceStatus.mastered;
      if (s.contains('learn')) return SentenceStatus.learning;
      if (s.contains('review') || s.contains('need')) return SentenceStatus.needsReview;
      if (s.contains('new')) return SentenceStatus.newCard;
    }
    return SentenceStatus.learning;
  }

  @override
  Widget build(BuildContext context) {
    final config = _statusConfig(status);
    final textColor = color ?? config.textColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOutlined == true ? Colors.transparent : config.bgColor,
        borderRadius: BorderRadius.circular(4),
        border: isOutlined == true ? Border.all(color: textColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (config.showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: textColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label ?? config.defaultLabel,
            style: AppTypography.labelSm.copyWith(color: textColor),
          ),
        ],
      ),
    );
  }

  _StatusConfig _statusConfig(SentenceStatus s) {
    return switch (s) {
      SentenceStatus.mastered => _StatusConfig(
          bgColor: const Color(0xFF064E3B).withAlpha(102),
          textColor: AppColors.successLight,
          defaultLabel: 'Mastered',
          showDot: false,
        ),
      SentenceStatus.learning => _StatusConfig(
          bgColor: const Color(0xFF78350F).withAlpha(102),
          textColor: AppColors.warningLight,
          defaultLabel: 'Learning',
          showDot: true,
        ),
      SentenceStatus.needsReview => _StatusConfig(
          bgColor: const Color(0xFF881337).withAlpha(102),
          textColor: AppColors.errorLight,
          defaultLabel: 'Needs Review',
          showDot: true,
        ),
      SentenceStatus.newCard => _StatusConfig(
          bgColor: AppColors.primary.withAlpha(51),
          textColor: AppColors.primaryLight,
          defaultLabel: 'New',
          showDot: false,
        ),
    };
  }
}

class _StatusConfig {
  final Color bgColor;
  final Color textColor;
  final String defaultLabel;
  final bool showDot;

  const _StatusConfig({
    required this.bgColor,
    required this.textColor,
    required this.defaultLabel,
    required this.showDot,
  });
}
