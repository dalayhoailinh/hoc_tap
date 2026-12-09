import 'package:app/api.dart';
import 'package:flutter/material.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  List<dynamic> _bookings = [];
  var _message = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await get('/bookings');
    if (mounted) setState(() => _bookings = data['bookings']);
  }

  Future<void> _cancel(String bookingId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận hủy vé'),
        content: const Text('Bạn có chắc muốn hủy vé này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Có'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await call('cancelBooking', {'bookingId': bookingId});
    } on FunctionsException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } finally {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_message.isNotEmpty)
          Text(_message, style: const TextStyle(color: Colors.red)),
        for (final booking in _bookings)
          ListTile(
            title: Text(
              '${booking['ticketTypeName']} × ${booking['quantity']}'
              ' · ${booking['totalAmount']}đ',
            ),
            subtitle: Text(booking['status']),
            trailing: booking['status'] == 'confirmed'
                ? TextButton(
                    onPressed: () => _cancel(booking['id']),
                    child: const Text('Hủy'),
                  )
                : null,
          ),
      ],
    );
  }
}
