import 'dart:ui';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';

class WebProfile extends StatefulWidget {
  const WebProfile({super.key});

  @override
  State<WebProfile> createState() => _WebProfileState();
}

class _WebProfileState extends State<WebProfile> {
  UserProfile? _userProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final repo = SupabaseRepository();
      final profile = await repo.getUserProfile();
      if (mounted) {
        setState(() {
          _userProfile = UserProfile.fromJson(profile);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showPaywallModal() {
    showGeneralDialog(
      context: context,
      barrierColor: AppColors.canvas.withValues(alpha: 0.85),
      barrierDismissible: true,
      barrierLabel: 'Paywall',
      pageBuilder: (context, animation, secondaryAnimation) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 672,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.stars, color: AppColors.primary, size: 24),
                            const SizedBox(width: 8),
                            Text('Lexicor Pro Membership', style: AppTypography.labelLg.copyWith(color: AppColors.primary)),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppColors.textMuted),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('Master Any Language Faster', style: AppTypography.displayLg.copyWith(fontSize: 40)),
                    const SizedBox(height: 12),
                    Text(
                      'Unlock unlimited capabilities with an elite toolset designed for rapid fluency.',
                      style: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 32),
                    _buildFeatureRow(Icons.electric_bolt, AppColors.primary, 'Unlimited AI Video & Audio Parsing', 'Instantly transcribe and extract vocabulary from any media.'),
                    const SizedBox(height: 16),
                    _buildFeatureRow(Icons.graphic_eq, AppColors.cyan, 'Instant Zero-Latency Audio Caching', 'Pre-computed neural voices for seamless learning.'),
                    const SizedBox(height: 16),
                    _buildFeatureRow(Icons.verified, AppColors.tertiary, 'Advanced Spaced Repetition (FSRS v4.5)', 'Optimized scheduling intervals for maximal retention.'),
                    const SizedBox(height: 40),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Text('\$29 / month', style: AppTypography.headlineSm),
                                const SizedBox(height: 8),
                                Text('Billed monthly', style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primary, width: 2),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('SAVE 45%', style: AppTypography.labelSm.copyWith(color: AppColors.surfaceHigh)),
                                ),
                                const SizedBox(height: 12),
                                Text('\$16 / month', style: AppTypography.headlineSm),
                                const SizedBox(height: 8),
                                Text('\$192 billed annually', style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
                                const SizedBox(height: 8),
                                const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ExecutiveButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        text: 'Start 7 Day Free Trial →',
                        isPrimary: true,
                        height: 56,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text('No charge for 7 days. Cancel anytime.', style: AppTypography.labelSm.copyWith(color: AppColors.textMuted)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeatureRow(IconData icon, Color color, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.labelLg),
              const SizedBox(height: 4),
              Text(subtitle, style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_userProfile != null ? 'Workspace Settings • ${_userProfile!.displayName}' : 'Workspace Settings', style: AppTypography.displaySm),
                    ExecutiveButton(
                      onPressed: _showPaywallModal,
                      text: 'Upgrade to Pro',
                      icon: Icons.star,
                      isPrimary: true,
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                _buildConfigList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfigList() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildConfigItem(Icons.file_download, AppColors.primary, 'Export Data', 'Download all your lexemes as CSV'),
          const Divider(color: AppColors.border, height: 1),
          _buildConfigItem(Icons.translate, AppColors.cyanLight, 'Language Preferences', 'Manage target & native languages'),
          const Divider(color: AppColors.border, height: 1),
          _buildConfigItem(Icons.record_voice_over, AppColors.tertiary, 'Audio Playback', 'Adjust speed and voice model'),
          const Divider(color: AppColors.border, height: 1),
          _buildConfigItem(Icons.flag, AppColors.cyan, 'Daily Study Goal', 'Set practice time target'),
          const Divider(color: AppColors.border, height: 1),
          _buildConfigItem(Icons.memory, AppColors.primaryTint, 'Spaced Repetition', 'FSRS v4.5 configuration', trailingText: 'Active'),
          const Divider(color: AppColors.border, height: 1),
          _buildConfigItem(Icons.notifications_active, AppColors.onSurfaceVariant, 'Notifications', 'Manage daily reminders'),
          const Divider(color: AppColors.border, height: 1),
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.logout, color: AppColors.errorMuted),
            ),
            title: Text('Sign Out', style: AppTypography.labelLg.copyWith(color: AppColors.errorMuted)),
            subtitle: Text('Log out of your account', style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
            onTap: () { Supabase.instance.client.auth.signOut(); },
          ),
        ],
      ),
    );
  }

  Widget _buildConfigItem(IconData icon, Color iconColor, String title, String subtitle, {String? trailingText}) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: AppTypography.labelLg),
      subtitle: Text(subtitle, style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(trailingText, style: AppTypography.labelSm.copyWith(color: AppColors.textMuted)),
            ),
            const SizedBox(width: 8),
          ],
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
      onTap: () {},
    );
  }
}


