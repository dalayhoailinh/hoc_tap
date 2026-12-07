import 'package:app/api.dart';
import 'package:flutter/material.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  List<dynamic> _bookings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await get('/bookings');
    if (mounted) setState(() => _bookings = data['bookings']);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final booking in _bookings)
          ListTile(
            title: Text(
              '${booking['ticketTypeName']} × ${booking['quantity']}'
              ' · ${booking['totalAmount']}đ',
            ),
            subtitle: Text(booking['status']),
          ),
      ],
    );
  }
}
