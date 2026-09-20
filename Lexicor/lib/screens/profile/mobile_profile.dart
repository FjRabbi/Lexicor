import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';

class MobileProfile extends StatefulWidget {
  const MobileProfile({super.key});

  @override
  State<MobileProfile> createState() => _MobileProfileState();
}

class _MobileProfileState extends State<MobileProfile> with SingleTickerProviderStateMixin {
  UserProfile? _userProfile;
  int _sentenceCount = 0;
  bool _isLoading = true;
  late final AnimationController _pulseController;
  
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _loadData();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final repo = SupabaseRepository();
      final profile = await repo.getUserProfile();
      final sentences = await repo.getAllSentences();
      if (mounted) {
        setState(() {
          _userProfile = UserProfile.fromJson(profile);
          _sentenceCount = sentences.length;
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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                child: Column(
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildMetricsGrid(),
                    const SizedBox(height: 24),
                    _buildUpgradeCard(),
                    const SizedBox(height: 24),
                    _buildConfigList(),
                    const SizedBox(height: 32),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
            _buildStickyCTA(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(1),
              decoration: const BoxDecoration(
                color: AppColors.surfaceHigh,
                shape: BoxShape.circle,
              ),
              child: const CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.surfaceContainer,
                child: Icon(Icons.person, size: 48, color: AppColors.textMuted),
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: AppColors.surfaceHigh,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: AppColors.cyan,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified, size: 14, color: AppColors.canvas),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(_userProfile?.displayName ?? 'User', style: AppTypography.headlineLg),
        const SizedBox(height: 4),
        Text('Diplomatic & Corporate German B2', style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _pulseController.value,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.cyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }
              ),
              const SizedBox(width: 8),
              Text('FREE TIER • $_sentenceCount LEXEMES SAVED', style: AppTypography.labelSm),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsGrid() {
    return Row(
      children: [
        Expanded(
          child: MetricTile(
            title: 'Streak Days',
            value: (_userProfile?.streakDays ?? 0).toString(),
            icon: Icons.local_fire_department,
            iconColor: AppColors.primaryTint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MetricTile(
            title: 'Retention',
            value: '94.2%',
            icon: Icons.query_stats,
            iconColor: AppColors.cyan,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MetricTile(
            title: 'Mastered',
            value: '0',
            icon: Icons.task_alt,
            iconColor: AppColors.cyanLight,
          ),
        ),
      ],
    );
  }

  Widget _buildUpgradeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHigh, AppColors.surfaceContainer, AppColors.canvas],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bolt, size: 14, color: AppColors.surfaceHigh),
                const SizedBox(width: 4),
                Text('Pro Tier', style: AppTypography.labelSm.copyWith(color: AppColors.surfaceHigh)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Upgrade to Lexicor Pro', style: AppTypography.headlineSm),
          const SizedBox(height: 4),
          Text('Master any language faster with unlimited practice.', style: AppTypography.bodySm.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFeatureBadge(Icons.subtitles, AppColors.cyanLight, 'Unlimited AI Transcripts'),
              _buildFeatureBadge(Icons.cached, AppColors.primaryTint, 'Instant Audio Cache'),
              _buildFeatureBadge(Icons.all_inclusive, AppColors.cyan, 'Unlimited Card Reviews'),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.verified_user, size: 16, color: AppColors.cyan),
              const SizedBox(width: 8),
              Text('Secure Checkout', style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
              const Spacer(),
              Text('\$19.99 / mo', style: AppTypography.labelLg),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildFeatureBadge(IconData icon, Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: AppTypography.labelSm),
        ],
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

  Widget _buildFooter() {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            Supabase.instance.client.auth.signOut();
          },
          child: Text('Sign Out', style: AppTypography.labelLg.copyWith(color: AppColors.errorMuted)),
        ),
        const SizedBox(height: 16),
        Text('Lexicor v1.0.0 (Build 42)', style: AppTypography.labelSm.copyWith(color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildStickyCTA() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLow,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: ExecutiveButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Coming soon')),
          );
        },
        text: 'UNLOCK UNLIMITED PRACTICE',
        icon: Icons.lock_open,
        isPrimary: true,
        height: 56,
      ),
    );
  }
}
