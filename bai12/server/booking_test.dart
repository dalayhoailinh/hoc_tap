import 'booking.dart';

void main() {
  final types = [
    {'id': 'vip', 'name': 'VIP', 'price': 500000, 'quantity': 3, 'sold': 2},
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

  final ca2 = planBooking({'ticketTypeId': 'free', 'quantity': 1}, types, 0);
  check('Loại vé bịa', ca2['code'].toString(), 'ticket-type-not-found');

  final ca3 = planBooking({'ticketTypeId': 'vip', 'quantity': 2}, types, 0);
  check('Mua quá số còn', ca3['code'].toString(), 'sold-out');

  final ca4 = planBooking({'ticketTypeId': 'vip', 'quantity': 1}, types, 4);
  check('Đủ 4 đơn rồi', ca4['code'].toString(), 'booking-limit');

  print('$passed/$total ca đúng');
}
