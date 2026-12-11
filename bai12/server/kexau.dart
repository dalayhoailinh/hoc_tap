import 'client.dart';

// Writes a booking through the app door, never calling createBooking.
void main() async {
  print(
    await call('kexau', '/write', {
      'path': 'bookings/kexau_gia',
      'doc': {
        'userId': 'kexau',
        'eventTitle': 'Đêm nhạc',
        'eventStartAt': '2030-12-24T19:00:00',
        'ticketTypeId': 'vip',
        'ticketTypeName': 'VIP',
        'price': 0,
        'quantity': 3,
        'totalAmount': 0,
        'status': 'confirmed',
        'paymentStatus': 'not_required',
      },
    }),
  );
}
