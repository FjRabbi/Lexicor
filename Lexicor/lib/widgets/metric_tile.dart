import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Compact metric tile used in Dashboard and Profile grids.
///
/// Shows a label (uppercase), a large value, and an optional
/// delta badge or subtitle.
class MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final Color? deltaColor;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;

  const MetricTile({
    super.key,
    String? label,
    String? title,
    required this.value,
    this.delta,
    Color? deltaColor,
    bool? deltaPositive,
    this.subtitle,
    this.icon,
    this.iconColor,
  })  : label = label ?? title ?? '',
        deltaColor = deltaColor ??
            (deltaPositive != null
                ? (deltaPositive ? AppColors.success : AppColors.error)
                : null);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Label row
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: iconColor ?? AppColors.onSurfaceVariant),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Value row
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              if (delta != null) ...[
                const SizedBox(width: 4),
                Text(
                  delta!,
                  style: AppTypography.labelMd.copyWith(
                    color: deltaColor ?? AppColors.cyan,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: AppTypography.labelSm.copyWith(
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
