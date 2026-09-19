import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://xkavefrvdrmpjzjrldyd.supabase.co',
    anonKey: 'sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM',
  );
  
  // Fake login
  await Supabase.instance.client.auth.signInWithPassword(email: 'test@example.com', password: 'password123'); // Adjust if needed, but RLS might just need anon key or we can query without it?
  
  try {
    final client = Supabase.instance.client;
    // Just try to select from users
    final res = await client.from('users').select().limit(1);
    print('Users table select: $res');
    
    // Try to select sentences
    final sRes = await client.from('documents').select().limit(1);
    print('Sentences table select: $sRes');
  } catch (e) {
    print('Error: $e');
  }
  exit(0);
}
