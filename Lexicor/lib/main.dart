import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'shell/responsive_shell.dart';
import 'repositories/repository.dart';
import 'widgets/lexicor_logo.dart';

const String _kThemePrefsKey = 'lexicor_theme_mode';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedLocalTheme = prefs.getString(_kThemePrefsKey);
  final initialTheme = savedLocalTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;

  await Supabase.initialize(
    url: 'https://xkavefrvdrmpjzjrldyd.supabase.co',
    publishableKey: 'sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM',
  );
  runApp(LexicorApp(initialThemeMode: initialTheme));
}

class LexicorApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  const LexicorApp({super.key, this.initialThemeMode = ThemeMode.light});

  @override
  State<LexicorApp> createState() => _LexicorAppState();
}

class _LexicorAppState extends State<LexicorApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  Future<void> _setThemeMode(ThemeMode mode, {bool persistToUser = true}) async {
    if (_themeMode != mode) {
      setState(() => _themeMode = mode);
    }
    final modeStr = mode == ThemeMode.dark ? 'dark' : 'light';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemePrefsKey, modeStr);
    } catch (_) {}

    if (persistToUser && Supabase.instance.client.auth.currentUser != null) {
      try {
        await Supabase.instance.client.auth.updateUser(
          UserAttributes(data: {'theme_mode': modeStr}),
        );
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lexicor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: AuthGate(
        themeMode: _themeMode,
        onThemeModeChanged: (mode) => _setThemeMode(mode, persistToUser: true),
        onUserThemeLoaded: (mode) => _setThemeMode(mode, persistToUser: false),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<ThemeMode> onUserThemeLoaded;

  const AuthGate({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onUserThemeLoaded,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  User? _user;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _user = Supabase.instance.client.auth.currentUser;
    if (_user != null) {
      _syncUserSession(_user!);
    }
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      final nextUser = data.session?.user;
      if (mounted) {
        setState(() => _user = nextUser);
      }
      if (nextUser != null) {
        await _syncUserSession(nextUser);
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _syncUserSession(User user) async {
    final savedTheme = (user.userMetadata?['theme_mode'] as String?)?.toLowerCase();
    if (savedTheme == 'dark') {
      widget.onUserThemeLoaded(ThemeMode.dark);
    } else if (savedTheme == 'light') {
      widget.onUserThemeLoaded(ThemeMode.light);
    }
    await SupabaseRepository().ensureUserRecordExists();
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) return const LoginScreen();
    return ResponsiveShell(
      key: ValueKey(_user!.id),
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUp = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _friendlyAuthError(Object error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Invalid email or password.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Please verify your email address before signing in.';
    }
    if (msg.contains('user already registered') || msg.contains('already exists')) {
      return 'An account with this email already exists.';
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (msg.contains('network') || msg.contains('socket')) {
      return 'Network error. Please check your internet connection.';
    }
    return 'Authentication failed. Please check your details and try again.';
  }

  Future<void> _submitEmailAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final emailValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailValid) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Please enter your password.');
      return;
    }
    if (_isSignUp && password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters long.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _info = null;
    });
    try {
      if (_isSignUp) {
        final res = await Supabase.instance.client.auth.signUp(
          email: email,
          password: password,
        );
        if (mounted && res.session == null) {
          setState(() => _info = 'Account created! Check your email to verify, then sign in.');
        }
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _info = null;
    });
    try {
      final redirectTo = kIsWeb
          ? '${Uri.base.origin}${Uri.base.path}'
          : 'io.supabase.lexicor://login-callback/';
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectTo,
        authScreenLaunchMode: LaunchMode.platformDefault,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _friendlyAuthError(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _guestLogin() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _info = null;
    });
    try {
      await Supabase.instance.client.auth.signInAnonymously();
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const LexicorLogo(size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lexicor',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              Text(
                                _isSignUp ? 'Create your account' : 'Sign in to sync your languages',
                                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Google Sign-In Button
                    OutlinedButton(
                      onPressed: _isLoading ? null : _signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: cs.outline),
                        backgroundColor: cs.surface,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'G',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Continue with Google',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(child: Divider(color: cs.outlineVariant)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or with email',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                          ),
                        ),
                        Expanded(child: Divider(color: cs.outlineVariant)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      onSubmitted: (_) => _submitEmailAuth(),
                      decoration: const InputDecoration(labelText: 'Password'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: cs.error, fontSize: 13)),
                    ],
                    if (_info != null) ...[
                      const SizedBox(height: 12),
                      Text(_info!, style: TextStyle(color: cs.primary, fontSize: 13)),
                    ],
                    const SizedBox(height: 20),

                    FilledButton(
                      onPressed: _isLoading ? null : _submitEmailAuth,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              _isSignUp ? 'Create Account' : 'Sign In',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                    ),
                    const SizedBox(height: 10),

                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => setState(() {
                                    _isSignUp = !_isSignUp;
                                    _error = null;
                                    _info = null;
                                  }),
                          child: Text(_isSignUp ? 'Have an account? Sign in' : 'Create account'),
                        ),
                        TextButton(
                          onPressed: _isLoading ? null : _guestLogin,
                          child: Text(
                            'Guest mode',
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
