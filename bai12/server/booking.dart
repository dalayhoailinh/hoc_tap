import 'dart:math';

const maxTicketsPerBooking = 10;
const maxBookingsPerUser = 4;

Map<String, dynamic> reject(String code, String message) {
  return {'ok': false, 'code': code, 'message': message};
}

Map<String, dynamic> planBooking(
  Map<String, dynamic> input, // ticketTypeId, quantity
  List<dynamic> ticketTypes, // id, name, price, quantity, sold
  int buyerBookingCount,
) {
  // check maxBookingsPerUser
  if (buyerBookingCount >= maxBookingsPerUser) {
    return reject(
      'booking-limit',
      'Mỗi người chỉ được đặt tối đa $maxBookingsPerUser đơn.',
    );
  }
  // check ticketTypeId
  final ticketType = ticketTypes.cast<Map<String, dynamic>?>().firstWhere(
    (t) => t?['id'] == input['ticketTypeId'],
    orElse: () => null,
  );
  if (ticketType == null) {
    return reject('ticket-type-not-found', 'Loại vé không tồn tại.');
  }
  // check quantity
  final left =
      (ticketType['quantity'] as int? ?? 0) - (ticketType['sold'] as int? ?? 0);
  final want = (input['quantity'] as int?) ?? 0;
  if (want <= 0) {
    return reject('invalid-quantity', 'Số lượng vé phải lớn hơn 0.');
  }
  if (want > maxTicketsPerBooking) {
    return reject(
      'too-many-tickets',
      'Mỗi đơn chỉ được đặt tối đa $maxTicketsPerBooking vé.',
    );
  }
  if (left < want) {
    return reject('sold-out', 'Vé "${ticketType['name']}" chỉ còn $left chỗ.');
  }

  return {
    'ok': true,
    'ticketTypeId': ticketType['id'],
    'ticketTypeName': ticketType['name'],
    'price': ticketType['price'],
    'quantity': want,
    'totalAmount': (ticketType['price'] as int) * want,
    'isFree': (ticketType['price'] as int) == 0,
  };
}

Map<String, dynamic> buildBookingDoc(
  String uid,
  Map<String, dynamic> event,
  Map<String, dynamic> plan,
  DateTime now,
) {
  final bool isFree = plan['isFree'];
  return {
    'userId': uid,
    'eventTitle': event['title'],
    'eventStartAt': event['startAt'],
    'ticketTypeId': plan['ticketTypeId'],
    'ticketTypeName': plan['ticketTypeName'],
    'price': plan['price'],
    'quantity': plan['quantity'],
    'totalAmount': plan['totalAmount'],
    'status': isFree ? 'confirmed' : 'pending',
    'paymentStatus': isFree ? 'not_required' : 'awaiting',
    'createdAt': now.toIso8601String(),
  };
}

List<dynamic> applySold(
  List<dynamic> ticketTypes,
  String ticketTypeId,
  int quantity,
  int direction, // +1: sell, -1: refund
) {
  return [
    for (final t in ticketTypes)
      if (t['id'] == ticketTypeId)
        {...t, 'sold': max(0, t['sold'] + direction * quantity)}
      else
        t,
  ];
}

String? canCancel(Map<String, dynamic>? booking, String uid, DateTime now) {
  if (booking == null) return 'booking-not-found';
  if (uid != booking['userId']) return 'not-owner';
  if (booking['status'] != 'confirmed') return 'not-cancellable';
  if (!now.isBefore(DateTime.parse(booking['eventStartAt'] as String)))
    return 'event-started';
  return null;
}

bool stockReturnedByWriter(Object? before, Object? after) => before != after;
