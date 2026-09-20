import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/language_selector.dart';

/// Top header bar (64px) used on both mobile and web.
///
/// Mobile: Logo lockup + screen title + language selector pill.
/// Desktop: Deck switcher + Weekly Target badge + user profile monogram.
class LexicorHeader extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String?>? onLanguageChanged;
  final String screenTitle;
  final bool isDesktop;

  const LexicorHeader({
    super.key,
    required this.currentLanguage,
    this.onLanguageChanged,
    this.screenTitle = 'Dashboard',
    this.isDesktop = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: isDesktop ? _buildDesktopHeader() : _buildMobileHeader(),
    );
  }

  Widget _buildMobileHeader() {
    return Row(
      children: [
        // Logo lockup
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: const Text(
            'L',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LEXICOR',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.cyanMuted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                screenTitle,
                style: AppTypography.headlineSm.copyWith(fontSize: 16),
              ),
            ],
          ),
        ),
        LanguageSelector(
          currentLanguage: currentLanguage,
          onChanged: onLanguageChanged,
        ),
      ],
    );
  }

  Widget _buildDesktopHeader() {
    return Row(
      children: [
        // Deck switcher
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // German flag
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  width: 20,
                  height: 14,
                  child: Column(
                    children: [
                      Expanded(child: Container(color: const Color(0xFF000000))),
                      Expanded(child: Container(color: const Color(0xFFDD0000))),
                      Expanded(child: Container(color: const Color(0xFFFFCE00))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'German B2 Mastery',
                style: AppTypography.labelLg,
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.cyan,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.expand_more,
                size: 18,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
        const Spacer(),
        // Weekly target badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.trending_up, size: 16, color: AppColors.cyan),
              const SizedBox(width: 6),
              Text(
                'Weekly Target: 96%',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // User profile monogram
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            'AV',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
