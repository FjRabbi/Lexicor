import 'package:flutter/material.dart';
import '../models/language_info.dart';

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
    final cs = Theme.of(context).colorScheme;
    final active = LanguageInfo.fromCode(currentLanguage);

    return PopupMenuButton<String>(
      onSelected: onChanged,
      offset: const Offset(0, 44),
      color: cs.surface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outline),
      ),
      itemBuilder: (context) => LanguageInfo.supported.map((lang) {
        final isSelected = lang.code == active.code;
        return PopupMenuItem<String>(
          value: lang.code,
          child: Row(
            children: [
              _FlagIcon(lang: lang),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  lang.name,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? cs.primary : cs.onSurface,
                  ),
                ),
              ),
              if (lang.hasNonLatinScript)
                Text(
                  'Pron.',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              if (isSelected) ...[
                const SizedBox(width: 6),
                Icon(Icons.check, size: 16, color: cs.primary),
              ],
            ],
          ),
        );
      }).toList(),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cs.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FlagIcon(lang: active),
            const SizedBox(width: 8),
            Text(
              active.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _FlagIcon extends StatelessWidget {
  final LanguageInfo lang;
  const _FlagIcon({required this.lang});

  @override
  Widget build(BuildContext context) {
    if (lang.code == 'ar') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Container(
          width: 18,
          height: 12,
          color: const Color(0xFF159654),
          alignment: Alignment.center,
          child: Container(width: 9, height: 2, color: Colors.white),
        ),
      );
    }
    if (lang.code == 'ja') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Container(
          width: 18,
          height: 12,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black12, width: 0.5),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFFBC002D),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    if (lang.code == 'zh') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Container(
          width: 18,
          height: 12,
          color: const Color(0xFFDE2910),
          alignment: Alignment.topLeft,
          padding: const EdgeInsets.all(2),
          child: Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: Color(0xFFFFDE00),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: 18,
        height: 12,
        child: Column(
          children: [
            Expanded(child: Container(color: lang.flagColors[0])),
            Expanded(child: Container(color: lang.flagColors[1])),
            Expanded(child: Container(color: lang.flagColors[2])),
          ],
        ),
      ),
    );
  }
}
