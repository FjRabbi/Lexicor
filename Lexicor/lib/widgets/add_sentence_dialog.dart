import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'executive_button.dart';
import '../repositories/repository.dart';

class AddSentenceDialog extends StatefulWidget {
  final String currentLanguage;

  const AddSentenceDialog({super.key, required this.currentLanguage});

  @override
  State<AddSentenceDialog> createState() => _AddSentenceDialogState();
}

class _AddSentenceDialogState extends State<AddSentenceDialog> {
  final _originalController = TextEditingController();
  final _translatedController = TextEditingController();
  final _repo = SupabaseRepository();
  
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _originalController.dispose();
    _translatedController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final original = _originalController.text.trim();
    final translated = _translatedController.text.trim();

    if (original.isEmpty || translated.isEmpty) {
      setState(() => _error = 'Both fields are required.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final island = await _repo.getOrCreateDefaultIsland(widget.currentLanguage);
      await _repo.addSentence(island.id, original, translated, '');
      if (mounted) {
        Navigator.of(context).pop(true); // Return success
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().contains('DUPLICATE_SENTENCE')
              ? 'This sentence already exists in your library.'
              : 'Failed to save sentence. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Add Sentence', style: AppTypography.headlineSm),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(false),
                  behavior: HitTestBehavior.opaque,
                  child: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            Text('Original Text (${widget.currentLanguage.toUpperCase()})', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            TextField(
              controller: _originalController,
              style: const TextStyle(color: AppColors.textPrimary),
              maxLines: 3,
              minLines: 1,
              decoration: _inputDecoration('e.g., Die Wirtschaft wächst weiter.'),
            ),
            const SizedBox(height: 16),
            
            Text('Translation', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            TextField(
              controller: _translatedController,
              style: const TextStyle(color: AppColors.textPrimary),
              maxLines: 3,
              minLines: 1,
              decoration: _inputDecoration('e.g., The economy continues to grow.'),
            ),
            
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: AppTypography.labelSm.copyWith(color: AppColors.error))),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ExecutiveButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(false),
                  isPrimary: false,
                ),
                const SizedBox(width: 16),
                _isLoading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: CircularProgressIndicator(color: AppColors.primary),
                      )
                    : ExecutiveButton(
                        label: 'Save',
                        onPressed: _save,
                        isPrimary: true,
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.surfaceLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }
}
