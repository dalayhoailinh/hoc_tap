import 'client.dart';

// An and Binh buy 2 VIP each at the same moment. Only 3 exist.
void main() async {
  final results = await Future.wait([
    call('an', '/createBooking', {
      'bookingIntentId': 'tranh-an',
      'ticketTypeId': 'vip',
      'quantity': 2,
    }),
    call('binh', '/createBooking', {
      'bookingIntentId': 'tranh-binh',
      'ticketTypeId': 'vip',
      'quantity': 2,
    }),
  ]);
  results.forEach(print);
}
