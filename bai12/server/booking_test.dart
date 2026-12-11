import 'booking.dart';

void main() {
  final event = {
    'id': 'e1',
    'title': 'Đêm nhạc',
    'startAt': '2030-12-24T21:00:00',
  };
  final types = [
    {'id': 'vip', 'name': 'VIP', 'price': 500000, 'quantity': 3, 'sold': 2},
    {'id': 'free', 'name': 'Free', 'price': 0, 'quantity': 10, 'sold': 0},
  ];

  var passed = 0;
  var total = 0;
  void check(String name, String actual, String expected) {
    total++;
    if (actual == expected) passed++;
    print(
      actual == expected
          ? 'OK   $name'
          : 'SAI  $name: ra $actual, mong $expected',
    );
  }

  final ca1 = planBooking(
    {'ticketTypeId': 'vip', 'quantity': 1, 'totalAmount': 1},
    types,
    0,
  );
  check('Tiền do server tính', ca1['totalAmount'].toString(), '500000');

  final ca2 = planBooking(
    {'ticketTypeId': 'not-found', 'quantity': 1},
    types,
    0,
  );
  check('Loại vé bịa', ca2['code'].toString(), 'ticket-type-not-found');

  final ca3 = planBooking({'ticketTypeId': 'vip', 'quantity': 2}, types, 0);
  check('Mua quá số còn', ca3['code'].toString(), 'sold-out');

  final ca4 = planBooking({'ticketTypeId': 'vip', 'quantity': 1}, types, 4);
  check('Đủ 4 đơn rồi', ca4['code'].toString(), 'booking-limit');

  final ca5 = applySold(types, 'vip', 1, 1);
  check('Bán 1 thì sold là 3', ca5.first['sold'].toString(), '3');
  check('Bán 1 thì name vẫn là VIP', ca5.first['name'].toString(), 'VIP');

  final ca6 = applySold(types, 'vip', 9, -1);
  check('Trả 9 thì sold là 0', ca6.first['sold'].toString(), '0');

  final ca7 = canCancel(
    buildBookingDoc(
      'an',
      event,
      planBooking({'ticketTypeId': 'free', 'quantity': 1}, types, 0),
      DateTime(2030, 12, 24, 19, 0, 0),
    ),
    'an',
    DateTime(2030, 12, 24, 20, 0, 0),
  );
  check('Chủ đơn hủy trước giờ diễn', ca7.toString(), 'null');

  final ca8 = canCancel(null, 'an', DateTime(2030, 12, 24, 20, 0, 0));
  check('Hủy đơn không có', ca8.toString(), 'booking-not-found');

  final ca9 = canCancel(
    buildBookingDoc(
      'an',
      event,
      planBooking({'ticketTypeId': 'free', 'quantity': 1}, types, 0),
      DateTime(2030, 12, 24, 19, 0, 0),
    ),
    'binh',
    DateTime(2030, 12, 24, 20, 0, 0),
  );
  check('Hủy đơn của người khác', ca9.toString(), 'not-owner');

  final ca10 = canCancel(
    buildBookingDoc(
      'an',
      event,
      planBooking({'ticketTypeId': 'vip', 'quantity': 1}, types, 0),
      DateTime(2030, 12, 24, 19, 0, 0),
    ),
    'an',
    DateTime(2030, 12, 24, 20, 0, 0),
  );
  check('Hủy đơn pending', ca10.toString(), 'not-cancellable');

  final ca11 = canCancel(
    buildBookingDoc(
      'an',
      event,
      planBooking({'ticketTypeId': 'free', 'quantity': 1}, types, 0),
      DateTime(2030, 12, 24, 19, 0, 0),
    ),
    'an',
    DateTime(2030, 12, 24, 21, 0, 0),
  );
  check('Hủy đơn đúng giờ diễn', ca11.toString(), 'event-started');

  check(
    'stockReturnedByWriter(null, t1) -> true',
    stockReturnedByWriter(null, 't1').toString(),
    'true',
  );
  check(
    'stockReturnedByWriter(null, null) -> false',
    stockReturnedByWriter(null, null).toString(),
    'false',
  );

  print('$passed/$total ca đúng');
}
