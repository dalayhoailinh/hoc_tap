import 'dart:convert';
import 'dart:io';
import 'dart:math';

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
  if (input['bookingIntentId'] is! String ||
      input['ticketTypeId'] is! String ||
      quantity is! int ||
      quantity < 1 ||
      quantity > maxTicketsPerBooking) {
    throw HttpsError(400, 'invalid-argument', 'Dữ liệu đặt vé không hợp lệ.');
  }

  // TEMP: check duplicate
  final bookingId = '${uid}_${input['bookingIntentId']}';

  return await runTransaction((tx) async {
    final event = await tx.get('events/e1');
    final booking = await tx.get('bookings/$bookingId');
    if (booking != null) {
      return {
        'bookingId': bookingId,
        'duplicate': true,
        'paymentRequired': booking['status'] == 'pending',
      };
    }
    if (event == null) {
      throw HttpsError(404, 'not-found', 'Sự kiện không tồn tại.');
    }
    final buyer = await tx.get('buyers/$uid');
    final count = buyer?['bookingCount'] as int? ?? 0;
    final plan = planBooking(input, event['ticketTypes'], count);
    if (plan['ok'] != true) {
      throw HttpsError(400, plan['code'], plan['message']);
    }
    tx.set(
      'bookings/$bookingId',
      buildBookingDoc(uid, event, plan, DateTime.now()),
    );
    tx.set('events/e1', {
      ...event,
      'ticketTypes': applySold(
        event['ticketTypes'],
        plan['ticketTypeId'],
        plan['quantity'],
        1,
      ),
      'ticketsSold': (event['ticketsSold'] as int? ?? 0) + plan['quantity'],
    });
    tx.set('buyers/$uid', {'bookingCount': count + 1});
    return {
      'bookingId': bookingId,
      'duplicate': false,
      'paymentRequired': !plan['isFree'],
    };
  });
}

// Reads first, then writes: call before any other write in `tx`
Future<void> releaseBooking(
  Tx tx,
  String bookingPath,
  Map<String, dynamic> booking,
  String toStatus,
) async {
  final event = await tx.get('events/e1');
  if (event == null) {
    throw HttpsError(404, 'not-found', 'Sự kiện không tồn tại.');
  }
  final buyer = await tx.get('buyers/${booking['userId']}');
  if (buyer != null) {
    tx.set('buyers/${booking['userId']}', {
      'bookingCount': max(0, (buyer['bookingCount'] as int? ?? 0) - 1),
    });
  }
  tx.set(bookingPath, {
    ...booking,
    'status': toStatus,
    'inventoryReleasedAt': DateTime.now().toIso8601String(),
    'cancelledAt': DateTime.now().toIso8601String(),
  });
  tx.set('events/e1', {
    ...event,
    'ticketTypes': applySold(
      event['ticketTypes'],
      booking['ticketTypeId'],
      booking['quantity'],
      -1,
    ),
    'ticketsSold': (event['ticketsSold'] as int? ?? 0) - booking['quantity'],
  });
}

Future<Map<String, dynamic>> cancelBooking(
  String uid,
  Map<String, dynamic> input,
) async {
  if (input['bookingId'] is! String) {
    throw HttpsError(400, 'invalid-argument', 'Dữ liệu hủy vé không hợp lệ.');
  }
  final bookingPath = 'bookings/${input['bookingId']}';
  return await runTransaction((tx) async {
    final booking = await tx.get(bookingPath);
    final code = canCancel(booking, uid, DateTime.now());
    if (code != null) {
      throw HttpsError(400, code, 'Bạn không thể hủy vé này.');
    }
    await releaseBooking(tx, bookingPath, booking!, 'cancelled');
    return {'ok': true};
  });
}

void onBookingStatusChanged(
  Map<String, dynamic> before,
  Map<String, dynamic> after,
) {
  if (before['status'] == after['status']) return;
  if (stockReturnedByWriter(
    before['inventoryReleasedAt'],
    after['inventoryReleasedAt'],
  )) {
    print('trigger: người hủy đã trả kho, bỏ qua');
    return;
  }
  if (after['status'] == 'cancelled') {
    final event = readDoc('events/e1')!;
    final int ticketCount = after['quantity'];
    writeDoc('events/e1', {
      ...event,
      'ticketTypes': applySold(
        event['ticketTypes'],
        after['ticketTypeId'],
        ticketCount,
        -1,
      ),
      'ticketsSold': event['ticketsSold'] - ticketCount,
    });
    print('trigger: trả $ticketCount vé về kho');
  }
}

// What the app may write through its own door
bool rules(String uid, String path, Map<String, dynamic> doc) {
  if (path.startsWith('bookings/')) {
    return false; // app cannot write bookings directly
  }
  return false;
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

  if (route == 'GET /bookings') {
    final mine =
        readCollection('bookings').where((b) => b['userId'] == uid).toList()
          ..sort(
            (a, b) =>
                DateTime.parse(b['createdAt'] as String)
                    .compareTo(DateTime.parse(a['createdAt'] as String)),
          );
    return send(req, 200, {'bookings': mine});
  }

  if (route == 'POST /cancelBooking') {
    return send(req, 200, await cancelBooking(uid, body));
  }

  // App door: like the client SDK writing straight to the database
  if (route == 'POST /write') {
    final String path = body['path'];
    final Map<String, dynamic> doc = body['doc'];
    if (!rules(uid, path, doc)) {
      throw HttpsError(403, 'permission-denied', 'Không được phép thực hiện.');
    }
    writeDoc(path, doc);
    return send(req, 200, {'ok': true});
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
  onBookingUpdated = onBookingStatusChanged;
  final server = await HttpServer.bind('localhost', 3000);
  print('Server chạy ở http://localhost:3000');
  server.listen(handle);
}
