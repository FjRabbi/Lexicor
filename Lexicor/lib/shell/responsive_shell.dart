import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/repository.dart';
import '../services/audio_service.dart';
import '../screens/phrasebook/phrasebook_screen.dart';
import '../screens/practice/practice_screen.dart';
import '../screens/progress/progress_settings_screen.dart';
import '../widgets/language_selector.dart';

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

  @override
  void initState() {
    super.initState();
    AudioService().init();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      final profile = await _repo.getUserProfile();
      if (mounted) {
        setState(() {
          _userProfile = UserProfile.fromJson(profile);
          _currentLanguage = _userProfile!.currentLearningLanguage.toLowerCase();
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

    int goalPct = 0;
    if (_userProfile != null && _userProfile!.dailyGoal > 0) {
      goalPct = ((_userProfile!.cardsReviewedToday / _userProfile!.dailyGoal) * 100)
          .clamp(0, 100)
          .round();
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
      ),
    ];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Brand
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'L',
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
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
                    const SizedBox(width: 28),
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
                    const SizedBox(width: 10),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: cs.secondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Goal: $goalPct%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.onSecondary,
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
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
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
    const labels = ['Dashboard', 'Practice', 'Settings'];

    return Container(
      padding: const EdgeInsets.all(4),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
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
