import 'dart:convert';
import 'dart:io';

import 'db.dart';

void send(HttpRequest req, int status, Object body) {
  print('${req.method} ${req.uri.path} -> $status');
  req.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body))
    ..close();
}

Future<void> handle(HttpRequest req) async {
  final route = '${req.method} ${req.uri.path}';

  if (route == 'GET /event') {
    return send(req, 200, readDoc('events/e1')!);
  }
  send(req, 404, {'error': 'Không có đường này'});
}

void main() async {
  if (readDoc('events/e1') == null) {
    writeDoc('events/e1', {
      'title': 'Đêm nhạc',
      'startAt': '2030-12-24T19:00:00',
      'ticketsSold': 0,
      'ticketTypes': [
        {'id': 'moi', 'name': 'Vé mời', 'price': 0, 'quantity': 5, 'sold': 0},
        {'id': 'vip', 'name': 'VIP', 'price': 500000, 'quantity': 3, 'sold': 0},
      ],
    });
  }
  final server = await HttpServer.bind('localhost', 3000);
  print('Server chạy ở http://localhost:3000');
  server.listen(handle);
}
