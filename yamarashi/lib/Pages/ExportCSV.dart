import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';

Future<void> exportToCSV(List<Map<String, dynamic>> transactions) async {
  List<List<dynamic>> rows = [];

  // Header
  rows.add(["Subcategoría", "Monto", "Fecha", "Observaciones"]);

  for (var transaction in transactions) {
    rows.add([
      transaction['subcategoryId'],
      transaction['amount'],
      transaction['date'].toDate(),
      transaction['observations'],
    ]);
  }

  String csv = const ListToCsvConverter().convert(rows);
  String dir = (await getApplicationDocumentsDirectory()).path;
  File file = File('$dir/transactions.csv');
  await file.writeAsString(csv);
}
