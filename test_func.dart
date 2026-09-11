import 'dart:io';
import 'dart:convert';
void main() async {
  final req = await HttpClient().postUrl(Uri.parse('https://xkavefrvdrmpjzjrldyd.supabase.co/functions/v1/youtube_import'));
  req.headers.add('Authorization', 'Bearer sb_publishable_kSDkb9BaS7FV7Q0Bgy3AoA_99aKtxGM');
  req.headers.add('Content-Type', 'application/json');
  req.write(jsonEncode({'url':'https://youtube.com/watch?v=123', 'targetLang':'es'}));
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  print(res.statusCode);
  print(body);
  exit(0);
}
