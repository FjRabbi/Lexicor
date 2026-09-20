import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'theme/app_typography.dart';
import 'widgets/executive_button.dart';
import 'shell/responsive_shell.dart';
import 'repositories/repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xkavefrvdrmpjzjrldyd.supabase.co',
    publishableKey: 'sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM',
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
      theme: AppTheme.dark(),
      home: const AuthGate(),
    );
  }
}

// ─── AUTH GATE ────────────────────────────────────────────────────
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
    return const ResponsiveShell();
  }
}

// ─── LOGIN SCREEN ────────────────────────────────────────────────
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand logo
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  'L',
                  style: AppTypography.headlineXl.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Lexicor', style: AppTypography.displayLg),
              const SizedBox(height: 8),
              Text(
                'Executive Language Acquisition',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 48),
              ExecutiveButton(
                label: 'ENTER GUEST MODE',
                icon: Icons.login,
                onTap: () =>
                    Supabase.instance.client.auth.signInAnonymously(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
