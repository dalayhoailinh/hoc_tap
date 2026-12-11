import 'dart:convert';
import 'dart:io';

// A real database is far away: every read takes a moment.
const latency = Duration(milliseconds: 100);

// One collection = one file (bookings.txt). One JSON doc per line.
List<Map<String, dynamic>> readCollection(String name) {
  final file = File('$name.txt');
  if (!file.existsSync()) return [];
  return [
    for (final line in file.readAsLinesSync())
      if (line.isNotEmpty) jsonDecode(line),
  ];
}

// path: 'bookings/an_1' -> file bookings.txt, id an_1.
Map<String, dynamic>? readDoc(String path) {
  final name = path.split('/')[0];
  final id = path.split('/')[1];
  for (final doc in readCollection(name)) {
    if (doc['id'] == id) return doc;
  }
  return null;
}

void writeDoc(String path, Map<String, dynamic> doc) {
  final name = path.split('/')[0];
  final id = path.split('/')[1];
  final docs = readCollection(name);
  docs.removeWhere((old) => old['id'] == id);
  docs.add({'id': id, ...doc});
  File('$name.txt')
      .writeAsStringSync(docs.map((d) => '${jsonEncode(d)}\n').join());
}

var version = 0;

class Tx {
  final int startVersion;

  Tx(this.startVersion);

  final draft = <String, Map<String, dynamic>>{};

  Future<Map<String, dynamic>?> get(String path) async {
    await Future.delayed(latency);
    return readDoc(path);
  }

  void set(String path, Map<String, dynamic> doc) {
    draft[path] = doc;
  }
}

// Runs after a booking doc changes, with the doc before and after
void Function(Map<String, dynamic> before, Map<String, dynamic> after)?
onBookingUpdated;

Future<Map<String, dynamic>> runTransaction(
  Future<Map<String, dynamic>> Function(Tx tx) body,
) async {
  while (true) {
    final tx = Tx(version);
    final result = await body(tx);
    if (tx.startVersion != version) {
      print('Bị xung đột, thử lại...');
      continue;
    }
    final before = {for (final path in tx.draft.keys) path: readDoc(path)};
    tx.draft.forEach(writeDoc);
    version++;
    for (final path in tx.draft.keys) {
      final old = before[path];
      if (path.startsWith('bookings/') && old != null) {
        onBookingUpdated?.call(old, tx.draft[path]!);
      }
    }
    return result;
  }
}
