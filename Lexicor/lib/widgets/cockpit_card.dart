import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable card container following Executive Precision design language.
///
/// Solid [surfaceLow] fill, crisp 1px [border] keyline, 8px radius.
/// Zero drop-shadows — depth is achieved through tonal surface tiers.
class CockpitCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;

  const CockpitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 8,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
  }
}
