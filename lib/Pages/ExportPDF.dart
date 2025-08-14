import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

class Expens extends StatefulWidget {
  const Expens({super.key});

  @override
  _ExpensState createState() => _ExpensState();
}




Future<void> exportToPDF(List<Map<String, dynamic>> transactions) async {
  final pdf = pw.Document();

  pdf.addPage(pw.Page(build: (pw.Context context) {
    return pw.Column(
      children: [
        pw.Text('Historial de Transacciones', style: pw.TextStyle(fontSize: 24)),
        pw.SizedBox(height: 20),
        pw.Table.fromTextArray(
          context: context,
          data: <List<String>>[
            <String>['Subcategoría', 'Monto', 'Fecha', 'Observaciones'],
            ...transactions.map((transaction) {
              return [
                transaction['subcategoryId'] as String,
                transaction['amount'].toString(),
                transaction['date'].toDate().toString(),
                transaction['observations'] as String,
              ];
            }).toList(),
          ],
        ),
      ],
    );
  }));

  String dir = (await getApplicationDocumentsDirectory()).path;
  File file = File('$dir/transactions.pdf');
  await file.writeAsBytes(await pdf.save());
}
