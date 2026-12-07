import 'dart:math';

import 'package:app/api.dart';
import 'package:flutter/material.dart';

class SelectionPage extends StatefulWidget {
  final VoidCallback onBooked;

  const SelectionPage({super.key, required this.onBooked});

  @override
  State<SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<SelectionPage> {
  List<dynamic> _ticketTypes = [];
  Map<String, dynamic>? _selected;
  var _quantity = 1;
  var _message = '';
  late final String _bookingIntentId = Random.secure()
      .nextInt(1 << 31)
      .toRadixString(16);
  int get _total => (_selected?['price'] ?? 0) * _quantity;

  Future<void> _load() async {
    final event = await get('/event');
    if (mounted) setState(() => _ticketTypes = event['ticketTypes']);
  }

  Future<void> _submit() async {
    try {
      final res = await call('createBooking', {
        'bookingIntentId': _bookingIntentId,
        'ticketTypeId': _selected!['id'],
        'quantity': _quantity,
      });
      if (mounted) {
        setState(
          () => _message = res['duplicate']
              ? 'Bạn đã đặt vé này rồi.'
              : res['paymentRequired']
              ? 'Bạn cần thanh toán.'
              : 'Đặt vé thành công.',
        );
        widget.onBooked();
      }
    } on FunctionsException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (e) {
      if (mounted) setState(() => _message = e.toString());
    } finally {
      _load();
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final type in _ticketTypes)
            ListTile(
              title: Text('${type['name']} · ${type['price']}đ'),
              subtitle: Text('Còn ${type['quantity'] - type['sold']}'),
              selected: type['id'] == _selected?['id'],
              onTap: () => setState(() => _selected = type),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => setState(() => _quantity--),
                icon: const Icon(Icons.remove),
              ),
              Text('$_quantity'),
              IconButton(
                onPressed: () => setState(() => _quantity++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text('Tổng: $_total đồng'),
          FilledButton(
            onPressed: _selected == null ? null : _submit,
            child: const Text('Xác nhận đặt vé'),
          ),
          Text(_message),
        ],
      ),
    );
  }
}
