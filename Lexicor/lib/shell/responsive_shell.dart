import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../repositories/repository.dart';
import '../services/audio_service.dart';
import '../screens/phrasebook/phrasebook_screen.dart';
import '../screens/practice/practice_screen.dart';
import '../screens/progress/progress_settings_screen.dart';
import '../widgets/interactive_guide_dialog.dart';
import '../widgets/language_selector.dart';
import '../widgets/lexicor_logo.dart';

class ResponsiveShell extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const ResponsiveShell({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  final SupabaseRepository _repo = SupabaseRepository();
  int _currentIndex = 0;
  String _currentLanguage = 'de';
  bool _showPronunciation = true;
  UserProfile? _userProfile;

  bool _guideChecked = false;

  @override
  void initState() {
    super.initState();
    AudioService().init();
    _loadUserProfile(syncLanguage: true);
    _maybeShowFirstTimeGuide();
  }

  Future<void> _maybeShowFirstTimeGuide() async {
    if (_guideChecked) return;
    _guideChecked = true;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final cloudDone = user.userMetadata?['onboarding_completed'] == true;
    if (cloudDone) return;

    final prefs = await SharedPreferences.getInstance();
    final localKey = 'lexicor_guide_seen_${user.id}';
    if (prefs.getBool(localKey) == true) return;

    // Wait a moment for the first frame so the dialog animates smoothly
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    await showInteractiveGuide(context);

    // Persist completion both locally and in Supabase Auth metadata
    await prefs.setBool(localKey, true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'onboarding_completed': true}),
      );
    } catch (_) {}
  }

  Future<void> _openGuideManually() async {
    if (!mounted) return;
    await showInteractiveGuide(context);
  }

  Future<void> _loadUserProfile({bool syncLanguage = false}) async {
    try {
      final profile = await _repo.getUserProfile();
      if (mounted) {
        final parsed = UserProfile.fromJson(profile);
        setState(() {
          _userProfile = parsed;
          if (syncLanguage) {
            _currentLanguage = parsed.currentLearningLanguage.toLowerCase();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _onLanguageChanged(String? newLang) async {
    if (newLang == null) return;
    await AudioService().stop();
    final normalized = newLang.toLowerCase();
    setState(() => _currentLanguage = normalized);
    await _repo.updateLearningLanguage(normalized);
  }

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
    _loadUserProfile();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= 768;

    final todayReviewed = _userProfile?.effectiveCardsReviewedToday ?? 0;
    final dailyGoal = _userProfile?.dailyGoal ?? 20;
    int goalPct = 0;
    if (dailyGoal > 0) {
      goalPct = ((todayReviewed / dailyGoal) * 100).clamp(0, 100).round();
    }

    final screens = [
      PhrasebookScreen(
        currentLanguage: _currentLanguage,
        showPronunciation: _showPronunciation,
      ),
      PracticeScreen(
        currentLanguage: _currentLanguage,
        showPronunciation: _showPronunciation,
        onReviewLogged: _loadUserProfile,
      ),
      ProgressSettingsScreen(
        currentLanguage: _currentLanguage,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
        showPronunciation: _showPronunciation,
        onShowPronunciationChanged: (v) => setState(() => _showPronunciation = v),
        onProfileUpdated: _loadUserProfile,
        onOpenGuide: _openGuideManually,
      ),
    ];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(isWide ? 72 : 64),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : 16,
                    vertical: isWide ? 10 : 8,
                  ),
                  child: Row(
                    children: [
                      // Brand
                      const LexicorLogo(size: 32),
                      const SizedBox(width: 10),
                      Text(
                        'Lexicor',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),

                      if (isWide) ...[
                        const SizedBox(width: 32),
                        _WebNavPills(
                          currentIndex: _currentIndex,
                          onSelected: _onTabSelected,
                        ),
                      ],

                      const Spacer(),

                      // Language Switcher
                      LanguageSelector(
                        currentLanguage: _currentLanguage,
                        onChanged: _onLanguageChanged,
                      ),

                      if (isWide) ...[
                        const SizedBox(width: 12),
                        Tooltip(
                          message: '$todayReviewed of $dailyGoal cards reviewed today',
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: cs.secondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Daily Goal: $goalPct%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _onTabSelected,
              backgroundColor: cs.surface,
              indicatorColor: cs.secondary,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.style_outlined),
                  selectedIcon: Icon(Icons.style),
                  label: 'Practice',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }
}

class _WebNavPills extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _WebNavPills({required this.currentIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const labels = ['Dashboard', 'Practice', 'Profile'];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (i) {
          final active = currentIndex == i;
          return GestureDetector(
            onTap: () => onSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: active ? cs.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? cs.onPrimary : cs.onSurfaceVariant,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
