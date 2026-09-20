import 'package:flutter/material.dart';
import '../repositories/repository.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/review/review_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/reader/reader_screen.dart';
import '../screens/profile/profile_screen.dart';
import 'bottom_nav_bar.dart';
import 'lexicor_sidebar.dart';
import 'lexicor_header.dart';

/// Top-level responsive scaffold that switches layout based on screen width.
///
/// - **Mobile (< 1024px):** Bottom nav bar + top header.
/// - **Desktop (≥ 1024px):** Persistent 256px left sidebar + top header.
class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  int _currentIndex = 0;
  String _currentLanguage = 'de';
  final _repo = SupabaseRepository();

  static const _screenTitles = [
    'Dashboard',
    'Review',
    'Library',
    'Reader',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLanguage();
  }

  Future<void> _loadUserLanguage() async {
    try {
      final profile = await _repo.getUserProfile();
      setState(() {
        _currentLanguage = profile['current_learning_language'] ?? 'de';
      });
    } catch (_) {
      // Use default language on error
    }
  }

  void _onLanguageChanged(String? newLang) async {
    if (newLang == null) return;
    setState(() => _currentLanguage = newLang);
    await _repo.updateLearningLanguage(newLang);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 1024;

    final screens = [
      DashboardScreen(currentLanguage: _currentLanguage),
      ReviewScreen(currentLanguage: _currentLanguage),
      LibraryScreen(currentLanguage: _currentLanguage),
      ReaderScreen(currentLanguage: _currentLanguage),
      const ProfileScreen(),
    ];

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            LexicorSidebar(
              currentIndex: _currentIndex,
              onTap: (i) => setState(() => _currentIndex = i),
            ),
            Expanded(
              child: Column(
                children: [
                  LexicorHeader(
                    currentLanguage: _currentLanguage,
                    onLanguageChanged: _onLanguageChanged,
                    screenTitle: _screenTitles[_currentIndex],
                    isDesktop: true,
                  ),
                  Expanded(
                    child: screens[_currentIndex],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile layout
    return Scaffold(
      body: Column(
        children: [
          LexicorHeader(
            currentLanguage: _currentLanguage,
            onLanguageChanged: _onLanguageChanged,
            screenTitle: _screenTitles[_currentIndex],
          ),
          Expanded(
            child: screens[_currentIndex],
          ),
        ],
      ),
      bottomNavigationBar: LexicorBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}
