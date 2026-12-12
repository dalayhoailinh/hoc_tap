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
  Map<String, dynamic>? _event;
  List<dynamic> _ticketTypes = [];
  Map<String, dynamic>? _selected;
  var _quantity = 1;
  var _message = '';
  late final String _bookingIntentId = Random.secure()
      .nextInt(1 << 31)
      .toRadixString(16);
  int get _total => (_selected?['price'] ?? 0) * _quantity;
  int get _maxQuantity {
    if (_selected == null) return 0;
    final available =
        (_selected!['quantity'] as int) - (_selected!['sold'] as int);
    if (available <= 0) return 0;
    return available;
  }

  Future<void> _load() async {
    final event = await get('/event');
    if (mounted) {
      setState(() {
        _event = event;
        _ticketTypes = event['ticketTypes'];
      });
    }
  }

  String _formatEventStart(String value) {
    final start = DateTime.parse(value).toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(start.day)}/${twoDigits(start.month)}/${start.year} '
        '${twoDigits(start.hour)}:${twoDigits(start.minute)}';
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_event != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _event!['title'] ?? 'Sự kiện',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatEventStart(_event!['startAt'] as String),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Đã bán ${_event!['ticketsSold'] ?? 0} vé',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
        Text('Loại vé', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        if (_ticketTypes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('Hiện chưa có loại vé.')),
          ),
        for (final type in _ticketTypes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: type['id'] == _selected?['id']
                  ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                  : colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: type['id'] == _selected?['id']
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() {
                  _selected = type;
                  _quantity = 1;
                }),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type['name'],
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Còn ${type['quantity'] - type['sold']} vé',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${type['price']}đ',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text('Số lượng', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              onPressed: _quantity > 1
                  ? () => setState(() => _quantity--)
                  : null,
              icon: const Icon(Icons.remove),
              style: IconButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text(
                '$_quantity',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              onPressed: _quantity < _maxQuantity
                  ? () => setState(() => _quantity++)
                  : null,
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng cộng', style: theme.textTheme.titleSmall),
              Text(
                '$_total đồng',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: _maxQuantity == 0 || _quantity > _maxQuantity
                ? null
                : _submit,
            child: const Text('Xác nhận đặt vé'),
          ),
        ),
        if (_message.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            _message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.primary,
            ),
          ),
        ],
      ],
    );
  }
}
