import 'dart:convert';
import 'dart:io';

Future<String> call(String uid, String path, Map<String, dynamic> body) async {
  final client = HttpClient();
  final req = await client.postUrl(Uri.parse('http://localhost:3000$path'));
  req.headers.set('authorization', 'Bearer $uid');
  req.add(utf8.encode(jsonEncode(body)));
  final res = await req.close();
  final text = await utf8.decoder.bind(res).join();
  client.close();
  return '$uid: ${res.statusCode} $text';
}
