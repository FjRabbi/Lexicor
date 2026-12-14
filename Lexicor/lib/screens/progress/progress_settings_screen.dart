import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';
import '../../repositories/repository.dart';

class ProgressSettingsScreen extends StatefulWidget {
  final String currentLanguage;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool showPronunciation;
  final ValueChanged<bool> onShowPronunciationChanged;
  final VoidCallback? onProfileUpdated;

  const ProgressSettingsScreen({
    super.key,
    required this.currentLanguage,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.showPronunciation,
    required this.onShowPronunciationChanged,
    this.onProfileUpdated,
  });

  @override
  State<ProgressSettingsScreen> createState() => _ProgressSettingsScreenState();
}

class _ProgressSettingsScreenState extends State<ProgressSettingsScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  UserProfile? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final profileMap = await _repo.getUserProfile();
      if (mounted) {
        setState(() {
          _profile = UserProfile.fromJson(profileMap);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeDailyGoal(int delta) async {
    final current = _profile?.dailyGoal ?? 20;
    final next = (current + delta).clamp(5, 100);
    if (next == current) return;
    await _repo.updateDailyGoal(next);
    await _loadData();
    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final goal = _profile?.dailyGoal ?? 20;
    final isDark = widget.themeMode == ThemeMode.dark;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Text(
              'Settings',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // Daily Target
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: const Text('Daily Study Target', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Number of cards to review per day'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton.outlined(
                          onPressed: () => _changeDailyGoal(-5),
                          icon: const Icon(Icons.remove, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '$goal',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => _changeDailyGoal(5),
                          icon: const Icon(Icons.add, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),

                  // Pronunciation Subtitles
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: const Text('Pronunciation Subtitles', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Show English-readable pronunciation for every language'),
                    value: widget.showPronunciation,
                    onChanged: widget.onShowPronunciationChanged,
                  ),
                  const Divider(),

                  // Light / Dark Mode
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(isDark ? 'Dark theme active' : 'Clean Google Light theme active'),
                    value: isDark,
                    onChanged: (v) => widget.onThemeModeChanged(v ? ThemeMode.dark : ThemeMode.light),
                  ),
                  const Divider(),

                  // Account & Sign Out
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: Text(
                      _profile?.displayName ?? 'Learner',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${_profile?.email ?? 'anonymous@lexicor.app'} • Synced'),
                    trailing: OutlinedButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error.withValues(alpha: 0.4)),
                      ),
                      child: const Text('Sign Out'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
