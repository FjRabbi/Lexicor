import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Executive-grade action buttons for Lexicor.
///
/// Three variants:
/// - **Primary**: Solid `#0066FF` background, white text.
/// - **Secondary**: Solid `surfaceLow` background, `border` outline.
/// - **Destructive**: Transparent, red text + red outline.
class ExecutiveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final ExecutiveButtonVariant variant;
  final bool isLoading;
  final double height;
  final bool expanded;

  const ExecutiveButton({
    super.key,
    String? label,
    String? text,
    VoidCallback? onTap,
    VoidCallback? onPressed,
    this.icon,
    ExecutiveButtonVariant variant = ExecutiveButtonVariant.primary,
    bool? isPrimary,
    bool? isSecondary,
    this.isLoading = false,
    this.height = 56,
    this.expanded = true,
  })  : label = label ?? text ?? '',
        onTap = onTap ?? onPressed,
        variant = isSecondary == true || isPrimary == false
            ? ExecutiveButtonVariant.secondary
            : variant;

  const ExecutiveButton.secondary({
    super.key,
    String? label,
    String? text,
    VoidCallback? onTap,
    VoidCallback? onPressed,
    this.icon,
    this.isLoading = false,
    this.height = 44,
    this.expanded = false,
  })  : label = label ?? text ?? '',
        onTap = onTap ?? onPressed,
        variant = ExecutiveButtonVariant.secondary;

  const ExecutiveButton.destructive({
    super.key,
    String? label,
    String? text,
    VoidCallback? onTap,
    VoidCallback? onPressed,
    this.icon,
    this.isLoading = false,
    this.height = 44,
    this.expanded = false,
  })  : label = label ?? text ?? '',
        onTap = onTap ?? onPressed,
        variant = ExecutiveButtonVariant.destructive;

  @override
  Widget build(BuildContext context) {
    final config = _variantConfig(variant);
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: expanded ? double.infinity : null,
        height: height,
        padding: expanded ? null : const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: config.bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: config.borderColor),
        ),
        alignment: Alignment.center,
        child: isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: config.textColor,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 22, color: config.textColor),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: AppTypography.labelLg.copyWith(
                      color: config.textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  _ButtonConfig _variantConfig(ExecutiveButtonVariant v) {
    return switch (v) {
      ExecutiveButtonVariant.primary => const _ButtonConfig(
          bgColor: AppColors.primary,
          borderColor: AppColors.primary,
          textColor: AppColors.onSurface,
        ),
      ExecutiveButtonVariant.secondary => const _ButtonConfig(
          bgColor: AppColors.surfaceLow,
          borderColor: AppColors.border,
          textColor: AppColors.onSurface,
        ),
      ExecutiveButtonVariant.destructive => const _ButtonConfig(
          bgColor: Colors.transparent,
          borderColor: AppColors.error,
          textColor: AppColors.error,
        ),
    };
  }
}

enum ExecutiveButtonVariant { primary, secondary, destructive }

class _ButtonConfig {
  final Color bgColor;
  final Color borderColor;
  final Color textColor;

  const _ButtonConfig({
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
  });
}
