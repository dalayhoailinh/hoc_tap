import 'package:app/pages/my_bookings_page.dart';
import 'package:app/pages/selection_page.dart';
import 'package:flutter/material.dart';

import '../api.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  var _tab = 0;
  late String _uid;

  @override
  void initState() {
    super.initState();
    _uid = uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Chọn vé' : 'Vé của tôi'),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              uid = uid == 'an' ? 'binh' : 'an';
              _uid = uid;
            }),
            child: Text('Tôi là: $_uid'),
          ),
        ],
      ),
      // New key: Flutter drops the old page and its State
      body: _tab == 0
          ? SelectionPage(
              key: ValueKey(uid),
              onBooked: () => setState(() => _tab = 1),
            )
          : MyBookingsPage(key: ValueKey(uid)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.event), label: 'Đặt vé'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Vé của tôi'),
        ],
      ),
    );
  }
}
