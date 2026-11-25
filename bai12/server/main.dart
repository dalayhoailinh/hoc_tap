import 'dart:convert';
import 'dart:io';

import 'booking.dart';
import 'db.dart';

class HttpsError {
  final int status;
  final String code;
  final String message;

  HttpsError(this.status, this.code, this.message);
}

void send(HttpRequest req, int status, Object body) {
  print('${req.method} ${req.uri.path} -> $status');
  req.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body))
    ..close();
}

Future<Map<String, dynamic>> createBooking(
  String uid,
  Map<String, dynamic> input,
) async {
  final quantity = input['quantity'];
  if (input['ticketTypeId'] is! String ||
      quantity is! int ||
      quantity < 1 ||
      quantity > maxTicketsPerBooking) {
    throw HttpsError(400, 'invalid-argument', 'Dữ liệu đặt vé không hợp lệ.');
  }
  final event = readDoc('events/e1');
  if (event == null) {
    throw HttpsError(404, 'event-not-found', 'Sự kiện không tồn tại.');
  }
  final plan = planBooking(input, event['ticketTypes'], 0);
  if (!plan['ok']) {
    throw HttpsError(400, plan['code'], plan['message']);
  }
  return plan;
}

Future<void> route(HttpRequest req) async {
  final route = '${req.method} ${req.uri.path}';
  final Map<String, dynamic> body = req.method == 'POST'
      ? jsonDecode(await utf8.decoder.bind(req).join())
      : {};

  if (route == 'GET /event') {
    return send(req, 200, readDoc('events/e1')!);
  }

  final header = req.headers.value('authorization');
  if (header == null || !header.startsWith('Bearer ')) {
    throw HttpsError(401, 'unauthenticated', 'Bạn cần đăng nhập.');
  }
  final uid = header.substring('Bearer '.length);
  if (route == 'POST /createBooking') {
    return send(req, 200, await createBooking(uid, body));
  }

  send(req, 404, {'error': 'Không có đường này'});
}

Future<void> handle(HttpRequest req) async {
  try {
    await route(req);
  } on HttpsError catch (e) {
    send(req, e.status, {'error': e.message, 'code': e.code});
  }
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
