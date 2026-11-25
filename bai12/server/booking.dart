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
