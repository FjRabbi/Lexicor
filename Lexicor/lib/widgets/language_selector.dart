import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Language selector pill (German flag + "DE" + dropdown arrow).
///
/// Used in both mobile header and web header. Tapping opens a
/// dropdown to switch target language.
class LanguageSelector extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String?>? onChanged;

  const LanguageSelector({
    super.key,
    required this.currentLanguage,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onChanged,
      offset: const Offset(0, 40),
      color: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border),
      ),
      itemBuilder: (context) => _languages.entries
          .map((e) => PopupMenuItem<String>(
                value: e.key,
                child: Text(
                  e.value,
                  style: AppTypography.labelLg.copyWith(
                    color: e.key == currentLanguage
                        ? AppColors.cyan
                        : AppColors.onSurface,
                  ),
                ),
              ))
          .toList(),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFlag(currentLanguage),
            const SizedBox(width: 6),
            Text(
              currentLanguage.toUpperCase(),
              style: AppTypography.labelMd.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlag(String langCode) {
    final colors = _flagColors[langCode] ?? [Colors.grey, Colors.grey, Colors.grey];
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: 16,
        height: 12,
        child: Column(
          children: [
            Expanded(child: Container(color: colors[0])),
            Expanded(child: Container(color: colors[1])),
            Expanded(child: Container(color: colors[2])),
          ],
        ),
      ),
    );
  }

  static const Map<String, String> _languages = {
    'de': '🇩🇪 German',
    'ar': '🇸🇦 Arabic',
    'fr': '🇫🇷 French',
    'id': '🇮🇩 Indonesian',
    'it': '🇮🇹 Italian',
    'ja': '🇯🇵 Japanese',
    'zh': '🇨🇳 Mandarin',
    'pt': '🇵🇹 Portuguese',
    'ru': '🇷🇺 Russian',
    'es': '🇪🇸 Spanish',
    'th': '🇹🇭 Thai',
  };

  static const Map<String, List<Color>> _flagColors = {
    'de': [Color(0xFF000000), Color(0xFFDD0000), Color(0xFFFFCE00)],
    'fr': [Color(0xFF002395), Color(0xFFFFFFFF), Color(0xFFED2939)],
    'es': [Color(0xFFAA151B), Color(0xFFF1BF00), Color(0xFFAA151B)],
    'it': [Color(0xFF009246), Color(0xFFFFFFFF), Color(0xFFCE2B37)],
    'pt': [Color(0xFF006600), Color(0xFFFF0000), Color(0xFF006600)],
    'ru': [Color(0xFFFFFFFF), Color(0xFF0039A6), Color(0xFFD52B1E)],
    'ja': [Color(0xFFFFFFFF), Color(0xFFBC002D), Color(0xFFFFFFFF)],
    'zh': [Color(0xFFDE2910), Color(0xFFDE2910), Color(0xFFDE2910)],
    'ar': [Color(0xFF006C35), Color(0xFFFFFFFF), Color(0xFF006C35)],
    'id': [Color(0xFFFF0000), Color(0xFFFFFFFF), Color(0xFFFF0000)],
    'th': [Color(0xFFED1C24), Color(0xFF241D4F), Color(0xFFED1C24)],
  };
}
