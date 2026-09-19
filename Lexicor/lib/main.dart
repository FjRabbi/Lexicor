import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:record/record.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'repositories/repository.dart';
import 'models/models.dart';
import 'services/audio_service.dart';
import 'screens/document_reader_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xkavefrvdrmpjzjrldyd.supabase.co',
    anonKey: 'sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM',
  );
  runApp(const LexicorApp());
}

class LexicorApp extends StatelessWidget {
  const LexicorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lexicor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF09090B), // Deep elegant black
        primaryColor: const Color(0xFF00F0FF), // Cyan accent
        textTheme: GoogleFonts.notoSansTextTheme(
          const TextTheme(
            displayLarge: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: -0.5),
            displayMedium: TextStyle(color: Color(0xFF00F0FF), fontSize: 24, fontWeight: FontWeight.w700),
            bodyLarge: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
            bodyMedium: TextStyle(color: Color(0xFFA1A1AA), fontSize: 16, fontWeight: FontWeight.w400),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ---------------------------------------------------------
// AUTH GATE
// ---------------------------------------------------------
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  User? _user;

  @override
  void initState() {
    super.initState();
    _user = Supabase.instance.client.auth.currentUser;
    Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      setState(() => _user = data.session?.user);
      if (_user != null) {
        await SupabaseRepository().ensureUserRecordExists();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) return const LoginScreen();
    return const AppShell();
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lexicor', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 56, color: const Color(0xFF00F0FF))),
              const SizedBox(height: 12),
              const Text('Neural Language Acquisition', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 18, letterSpacing: 1.2)),
              const Spacer(),
              PremiumButton(
                label: 'ENTER GUEST MODE',
                onTap: () => Supabase.instance.client.auth.signInAnonymously(),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// PREMIUM UI COMPONENTS
// ---------------------------------------------------------
class PremiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool isGhost;
  final bool isLoading;
  final Color glowColor;

  const PremiumButton({
    super.key, 
    required this.label, 
    this.onTap, 
    this.isGhost = false, 
    this.isLoading = false,
    this.glowColor = const Color(0xFF00F0FF)
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: isGhost ? null : LinearGradient(
            colors: [glowColor.withOpacity(0.8), glowColor.withOpacity(0.5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          color: isGhost ? Colors.transparent : null,
          border: isGhost ? Border.all(color: Colors.white24, width: 1.5) : null,
          boxShadow: isGhost ? [] : [
            BoxShadow(color: glowColor.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))
          ],
        ),
        alignment: Alignment.center,
        child: isLoading 
          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : Text(
              label,
              style: TextStyle(
                color: Colors.white, 
                fontSize: 16, 
                fontWeight: FontWeight.w700, 
                letterSpacing: 1.2
              ),
            ),
      ),
    );
  }
}

class PremiumCard extends StatelessWidget {
  final Widget child;
  const PremiumCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B), // Zinc 900
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 10))
        ],
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------
// APP SHELL & NAVIGATION
// ---------------------------------------------------------
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  String _currentLanguage = 'es';
  final _repo = SupabaseRepository();

  @override
  void initState() {
    super.initState();
    _loadUserLanguage();
  }

  Future<void> _loadUserLanguage() async {
    final profile = await _repo.getUserProfile();
    setState(() {
      _currentLanguage = profile['current_learning_language'] ?? 'es';
    });
  }

  void _onLanguageChanged(String? newLang) async {
    if (newLang == null) return;
    setState(() => _currentLanguage = newLang);
    await _repo.updateLearningLanguage(newLang);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(currentLanguage: _currentLanguage),
      ReviewScreen(currentLanguage: _currentLanguage),
      ManagerScreen(currentLanguage: _currentLanguage),
      DocumentReaderScreen(currentLanguage: _currentLanguage),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.black, // Root background
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Text('Lexicor', style: GoogleFonts.notoSans(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: DropdownButton<String>(
                    value: _currentLanguage,
                    dropdownColor: const Color(0xFF18181B),
                    style: GoogleFonts.notoSans(color: const Color(0xFF00F0FF), fontWeight: FontWeight.w600, fontSize: 16),
                    underline: const SizedBox(),
                    icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF00F0FF)),
                    onChanged: _onLanguageChanged,
                    items: const [
                      DropdownMenuItem(value: 'ar', child: Text('🇸🇦 Arabic')),
                      DropdownMenuItem(value: 'fr', child: Text('🇫🇷 French')),
                      DropdownMenuItem(value: 'de', child: Text('🇩🇪 German')),
                      DropdownMenuItem(value: 'id', child: Text('🇮🇩 Indonesian')),
                      DropdownMenuItem(value: 'it', child: Text('🇮🇹 Italian')),
                      DropdownMenuItem(value: 'ja', child: Text('🇯🇵 Japanese')),
                      DropdownMenuItem(value: 'zh', child: Text('🇨🇳 Mandarin')),
                      DropdownMenuItem(value: 'pt', child: Text('🇵🇹 Portuguese')),
                      DropdownMenuItem(value: 'ru', child: Text('🇷🇺 Russian')),
                      DropdownMenuItem(value: 'es', child: Text('🇪🇸 Spanish')),
                      DropdownMenuItem(value: 'th', child: Text('🇹🇭 Thai')),
                    ],
                  ),
                )
              ],
            ),
            body: screens[_currentIndex],
            bottomNavigationBar: Container(
              padding: const EdgeInsets.only(bottom: 24, top: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF09090B).withOpacity(0.9),
                border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNavItem(0, Icons.grid_view_rounded, 'Home'),
                  _buildNavItem(1, Icons.style_rounded, 'Learn'),
                  _buildNavItem(2, Icons.library_books_rounded, 'Library'),
                  _buildNavItem(3, Icons.article_rounded, 'Reader'),
                  _buildNavItem(4, Icons.person_rounded, 'Profile'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? const Color(0xFF00F0FF) : const Color(0xFF52525B);
    
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.notoSans(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// SCREENS
// ---------------------------------------------------------
class DashboardScreen extends StatefulWidget {
  final String currentLanguage;
  const DashboardScreen({super.key, required this.currentLanguage});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  int _streak = 0;
  int _totalCards = 0;
  int _cardsReviewedToday = 0;
  int _dailyGoal = 20;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadDashboardData();
    }
  }

  Future<void> _loadDashboardData() async {
    final profile = await _repo.getUserProfile();
    final sentences = await _repo.getSentencesForReview(widget.currentLanguage);
    
    // Check if last_study_date is today to accurately show today's reviews
    final lastStudyStr = profile['last_study_date'];
    int reviewedToday = 0;
    if (lastStudyStr != null) {
      final lastStudy = DateTime.parse(lastStudyStr);
      final today = DateTime.now();
      if (lastStudy.year == today.year && lastStudy.month == today.month && lastStudy.day == today.day) {
        reviewedToday = profile['cards_reviewed_today'] ?? 0;
      }
    }

    setState(() {
      _streak = profile['streak_count'] ?? 0;
      _cardsReviewedToday = reviewedToday;
      _dailyGoal = profile['daily_goal'] ?? 20;
      _totalCards = sentences.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double progress = (_cardsReviewedToday / _dailyGoal).clamp(0.0, 1.0);
    
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Overview', style: Theme.of(context).textTheme.displayLarge),
              const SizedBox(height: 32),
              Center(
                child: SizedBox(
                  height: 200, width: 200,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 16,
                        backgroundColor: const Color(0xFF18181B),
                        valueColor: AlwaysStoppedAnimation<Color>(progress >= 1.0 ? const Color(0xFF00F0FF) : const Color(0xFF8A2BE2)),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$_cardsReviewedToday / $_dailyGoal', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32)),
                          const SizedBox(height: 4),
                          const Text('Daily Goal', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 16)),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 48),
              Row(
                children: [
                  Expanded(
                    child: PremiumCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF3B30), size: 32),
                          const SizedBox(height: 16),
                          Text('$_streak', style: Theme.of(context).textTheme.displayLarge),
                          const SizedBox(height: 4),
                          const Text('Day Streak', style: TextStyle(color: Color(0xFFA1A1AA))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: PremiumCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.style_rounded, color: Color(0xFF00F0FF), size: 32),
                          const SizedBox(height: 16),
                          Text('$_totalCards', style: Theme.of(context).textTheme.displayLarge),
                          const SizedBox(height: 4),
                          const Text('To Review', style: TextStyle(color: Color(0xFFA1A1AA))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ManagerScreen extends StatefulWidget {
  final String currentLanguage;
  const ManagerScreen({super.key, required this.currentLanguage});

  @override
  State<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerScreenState extends State<ManagerScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _youtubeController = TextEditingController();
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  List<Sentence> _sentences = [];
  bool _isLoading = false;
  bool _isListening = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _loadSentences();
    _initSpeech();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _youtubeController.dispose();
    super.dispose();
  }

  void _initSpeech() async {
    await _speechToText.initialize();
    setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(onResult: _onSpeechResult);
    setState(() => _isListening = true);
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  void _onSpeechResult(result) {
    setState(() {
      _inputController.text = result.recognizedWords;
    });
  }

  @override
  void didUpdateWidget(ManagerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadSentences();
    }
  }

  Future<void> _loadSentences() async {
    final sentences = await _repo.getAllSentences(widget.currentLanguage);
    setState(() => _sentences = sentences);
  }

  Future<void> _addSentence() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final island = await _repo.getOrCreateDefaultIsland(widget.currentLanguage);
      String translation = "";
      try {
        final res = await Supabase.instance.client.functions.invoke('translate', body: {'text': text, 'targetLang': widget.currentLanguage});
        translation = res.data['translation'] ?? '...';
      } catch (e) {
        translation = '[${widget.currentLanguage.toUpperCase()}] $text';
      }

      await _repo.addSentence(island.id, text, translation, '');
      await _repo.updateStreak(); 
      _inputController.clear();
      await _loadSentences();
    } catch (e) {
      if (e.toString().contains('DUPLICATE_SENTENCE')) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Already in library', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
          backgroundColor: Colors.red[900],
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _importYouTube() async {
    final url = _youtubeController.text.trim();
    if (url.isEmpty) return;
    
    setState(() => _isImporting = true);
    try {
      final res = await Supabase.instance.client.functions.invoke('youtube_import', body: {'url': url, 'targetLang': widget.currentLanguage});
      final List<dynamic> vocab = res.data['vocabulary'] ?? [];
      
      if (vocab.isNotEmpty) {
        final island = await _repo.getOrCreateDefaultIsland(widget.currentLanguage);
        for (var word in vocab) {
          try {
            await _repo.addSentence(island.id, word['original'], word['translated'], '');
          } catch (e) {
            debugPrint("Error importing youtube word: $e");
          }
        }
        _youtubeController.clear();
        await _loadSentences();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Imported ${vocab.length} sentences from YouTube!', style: const TextStyle(color: Colors.white)),
            backgroundColor: const Color(0xFF00F0FF),
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to extract transcript: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red[900],
        ));
      }
    } finally {
      setState(() => _isImporting = false);
    }
  }

  Future<void> _deleteSentence(String id) async {
    await _repo.deleteSentence(id);
    await _loadSentences();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Library', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181B),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: TextField(
                      controller: _inputController,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: InputDecoration(
                        hintText: 'Store new sentence...',
                        hintStyle: const TextStyle(color: Color(0xFF52525B)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: _isListening ? const Color(0xFF00F0FF) : const Color(0xFF52525B),
                          ),
                          onPressed: _isListening ? _stopListening : _startListening,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _isLoading ? null : _addSentence,
                  child: Container(
                    height: 60, width: 60,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF00F0FF), Color(0xFF0080FF)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: const Color(0xFF00F0FF).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 4))]
                    ),
                    child: _isLoading 
                      ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Icon(Icons.add_rounded, color: Colors.white, size: 32),
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181B),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: TextField(
                      controller: _youtubeController,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: const InputDecoration(
                        hintText: 'Paste YouTube URL to extract vocab...',
                        hintStyle: TextStyle(color: Color(0xFF52525B)),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(20),
                        prefixIcon: Icon(Icons.youtube_searched_for, color: Color(0xFFFF0000)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _isImporting ? null : _importYouTube,
                  child: Container(
                    height: 60, width: 60,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFF0000), Color(0xFFCC0000)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: const Color(0xFFFF0000).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 4))]
                    ),
                    child: _isImporting 
                      ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Icon(Icons.download_rounded, color: Colors.white, size: 32),
                  ),
                )
              ],
            ),
            const SizedBox(height: 32),
            Expanded(
              child: ListView.builder(
                itemCount: _sentences.length,
                itemBuilder: (context, index) {
                  final s = _sentences[index];
                  final isNew = s.repetitions == 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.02)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(s.originalText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                          ),
                          if (isNew)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00F0FF).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('NEW', style: TextStyle(color: Color(0xFF00F0FF), fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(s.translatedText, style: const TextStyle(color: Color(0xFFA1A1AA)))),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF00F0FF)),
                            onPressed: () => AudioService().speak(s.originalText, widget.currentLanguage),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFF52525B)),
                            onPressed: () => _deleteSentence(s.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReviewScreen extends StatefulWidget {
  final String currentLanguage;
  const ReviewScreen({super.key, required this.currentLanguage});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}
class _ReviewScreenState extends State<ReviewScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioPlayer _shadowPlayer = AudioPlayer();
  late final AudioRecorder _audioRecorder;
  final AudioService _audioService = AudioService();
  
  bool _isPlaying = false;
  bool _isLooping = false;
  bool _isRecording = false;
  String? _recordedFilePath;

  bool _showAnswer = false;
  List<Sentence> _sentences = [];
  int _currentIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    
    _audioService.setCompletionHandler(() {
      if (mounted) {
        setState(() => _isPlaying = false);
        if (_isLooping) {
          _speakCurrent();
        }
      }
    });

    _loadSentences();
  }

  @override
  void dispose() {
    _audioService.stop();
    _shadowPlayer.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (await _audioRecorder.hasPermission()) {
      setState(() => _isRecording = true);
      // Generate a temporary file path
      final path = 'shadow_record_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(const RecordConfig(), path: path);
    }
  }

  Future<void> _stopRecording() async {
    final path = await _audioRecorder.stop();
    setState(() {
      _isRecording = false;
      _recordedFilePath = path;
    });
    if (path != null) {
      await _shadowPlayer.setFilePath(path);
      await _shadowPlayer.play();
    }
  }

  Future<void> _speakCurrent() async {
    if (_sentences.isEmpty) return;
    final text = _sentences[_currentIndex].translatedText;
    
    setState(() => _isPlaying = true);
    await _audioService.speak(text, widget.currentLanguage);
  }

  Future<void> _stopAudio() async {
    await _audioService.stop();
    setState(() => _isPlaying = false);
  }



  @override
  void didUpdateWidget(ReviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _stopAudio();
      setState(() {
        _isLoading = true;
        _isLooping = false;
      });
      _loadSentences();
    }
  }

  Future<void> _loadSentences() async {
    try {
      final sentences = await _repo.getSentencesForReview(widget.currentLanguage);
      setState(() {
        _sentences = sentences;
        _currentIndex = 0;
        _showAnswer = false;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading sentences: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _nextCard(bool isEasy) async {
    _stopAudio();
    if (_sentences.isNotEmpty) {
      final s = _sentences[_currentIndex];
      try {
        await _repo.logReview(s.id, isEasy, s.repetitions, s.easeFactor, s.intervalDays);
      } catch (e) {
        debugPrint("Error logging review: $e");
        // We still advance the card even if backend fails so UI doesn't lock
      }
    }
    
    setState(() {
      _showAnswer = false;
      if (_currentIndex < _sentences.length - 1) {
        _currentIndex++;
      } else {
        _sentences = [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF00F0FF)));
    
    if (_sentences.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF00F0FF), size: 80),
            const SizedBox(height: 24),
            Text('All caught up.', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28)),
            const SizedBox(height: 8),
            const Text('Add more cards to your library.', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 16)),
          ],
        ),
      );
    }

    final currentSentence = _sentences[_currentIndex];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF18181B),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Card ${_currentIndex + 1} of ${_sentences.length}', style: const TextStyle(color: Color(0xFF00F0FF), fontWeight: FontWeight.bold)),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                if (!_showAnswer) {
                  setState(() => _showAnswer = true);
                  if (_isLooping) _speakCurrent();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: const Color(0xFF18181B),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: _showAnswer ? const Color(0xFF00F0FF).withOpacity(0.5) : Colors.white.withOpacity(0.05)),
                  boxShadow: _showAnswer ? [BoxShadow(color: const Color(0xFF00F0FF).withOpacity(0.15), blurRadius: 40, offset: const Offset(0, 10))] : [],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentSentence.originalText,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32)
                    ),
                    if (_showAnswer) ...[
                      const SizedBox(height: 32),
                      Container(height: 1, color: Colors.white.withOpacity(0.1)),
                      const SizedBox(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              currentSentence.translatedText,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.displayMedium
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: Icon(_isPlaying ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded),
                            color: const Color(0xFF00F0FF),
                            iconSize: 48,
                            onPressed: _isPlaying ? _stopAudio : _speakCurrent,
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.loop_rounded),
                            color: _isLooping ? const Color(0xFF00F0FF) : const Color(0xFF52525B),
                            iconSize: 32,
                            onPressed: () {
                              setState(() => _isLooping = !_isLooping);
                              if (_isLooping && !_isPlaying) _speakCurrent();
                            },
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onLongPressStart: (_) => _startRecording(),
                            onLongPressEnd: (_) => _stopRecording(),
                            child: IconButton(
                              icon: const Icon(Icons.mic_rounded),
                              color: _isRecording ? const Color(0xFFFF3B30) : const Color(0xFF52525B),
                              iconSize: 32,
                              onPressed: () {}, // Handled by GestureDetector long press
                            ),
                          ),
                        ],
                      )
                    ] else ...[
                      const SizedBox(height: 48),
                      const Text('Tap to reveal', style: TextStyle(color: Color(0xFF52525B), fontSize: 16, fontWeight: FontWeight.w600))
                    ]
                  ],
                ),
              ),
            ),
            const Spacer(),
            if (_showAnswer)
              Row(
                children: [
                  Expanded(child: PremiumButton(label: 'Hard', isGhost: true, onTap: () => _nextCard(false), glowColor: const Color(0xFFFF3B30))),
                  const SizedBox(width: 16),
                  Expanded(child: PremiumButton(label: 'Good', onTap: () => _nextCard(true), glowColor: const Color(0xFF00F0FF))),
                ],
              )
            else
               const SizedBox(height: 64)
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profile', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 32),
            PremiumCard(
              child: Row(
                children: [
                  Container(
                    height: 72, width: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF8A2BE2), Color(0xFF00F0FF)]),
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: const Icon(Icons.person_rounded, size: 36, color: Colors.white),
                  ),
                  const SizedBox(width: 20),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Guest Learner', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Free Tier', style: TextStyle(color: Color(0xFF00F0FF), fontSize: 14, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const Spacer(),
            PremiumButton(
              label: 'Sign Out',
              isGhost: true,
              glowColor: const Color(0xFFA1A1AA),
              onTap: () => Supabase.instance.client.auth.signOut(),
            )
          ],
        ),
      ),
    );
  }
}
