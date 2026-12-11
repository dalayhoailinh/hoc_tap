import 'dart:convert';

import 'package:http/http.dart' as http;

// TEMP: the token is the users name
var uid = 'an';

Uri _url(String path) => Uri.parse('http://localhost:3000$path');

Map<String, String> _headers() => {'authorization': 'Bearer $uid'};

Future<Map<String, dynamic>> get(String path) async {
  final res = await http.get(_url(path), headers: _headers());
  return jsonDecode(res.body);
}

class FunctionsException {
  final String code;
  final String message;

  FunctionsException(this.code, this.message);
}

Future<Map<String, dynamic>> call(
  String name,
  Map<String, dynamic> data,
) async {
  final res = await http.post(
    _url('/$name'),
    headers: _headers(),
    body: jsonEncode(data),
  );
  final Map<String, dynamic> body = jsonDecode(res.body);
  if (res.statusCode != 200) {
    throw FunctionsException(body['code'] ?? '', body['error']);
  }
  return body;
}
