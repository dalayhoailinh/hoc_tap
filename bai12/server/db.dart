import 'dart:convert';
import 'dart:io';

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
