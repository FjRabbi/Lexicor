import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final url = Uri.parse('https://xkavefrvdrmpjzjrldyd.supabase.co/rest/v1/sentences?select=*');
  final request = await HttpClient().getUrl(url);
  request.headers.add('apikey', 'sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM');
  request.headers.add('Authorization', 'Bearer sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM');
  
  final response = await request.close();
  final responseBody = await response.transform(utf8.decoder).join();
  
  print('Status: ${response.statusCode}');
  print('Body: ${responseBody}');
  exit(0);
}
