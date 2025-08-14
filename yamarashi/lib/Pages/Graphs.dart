import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:charts_flutter/flutter.dart' as charts;

class Graphs extends StatefulWidget {
  const Graphs({super.key});

  @override
  _GraphsState createState() => _GraphsState();
}

class _GraphsState extends State<Graphs> {
  DateTime? startDate;
  DateTime? endDate;
  String? selectedCategory;
  double totalAmount = 0.0;
  List<DocumentSnapshot> categories = [];
  Map<String, String> categoryNames = {};
  Map<String, String> subcategoryNames = {};

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    final snapshot = await FirebaseFirestore.instance.collection('categorias').get();
    setState(() {
      categories = snapshot.docs;
      categoryNames = {
        for (var category in categories) category.id: category['nombre']
      };
    });
  }

  Future<void> fetchSubcategories(String categoryId) async {
    final snapshot = await FirebaseFirestore.instance.collection('subcategorias').where('categoryId', isEqualTo: categoryId).get();
    setState(() {
      subcategoryNames = {
        for (var subcategory in snapshot.docs) subcategory.id: subcategory['nombre']
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gráficos de gastos'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButton<String>(
              hint: const Text('Seleccionar Categoría'),
              value: selectedCategory,
              items: [
                DropdownMenuItem<String>(
                  value: null,
                  child: const Text('Todas las Categorías'),
                ),
                ...categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category.id,
                    child: Text(category['nombre']),
                  );
                }).toList(),
              ],
              onChanged: (newValue) {
                setState(() {
                  selectedCategory = newValue;
                  totalAmount = 0.0;
                  calculateTotalAmount();
                  if (newValue != null) {
                    fetchSubcategories(newValue);
                  }
                });
              },
              isExpanded: true,
            ),
            const SizedBox(height: 20),

            Text(
              'Monto Total: \$${totalAmount.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    startDate == null
                        ? 'Fecha de Inicio: No seleccionada'
                        : 'Fecha de Inicio: ${startDate!.toLocal().toString().split(' ')[0]}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: startDate ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        startDate = pickedDate;
                        calculateTotalAmount();
                      });
                    }
                  },
                  child: const Text('Seleccionar Fecha de Inicio'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    endDate == null
                        ? 'Fecha de Fin: No seleccionada'
                        : 'Fecha de Fin: ${endDate!.toLocal().toString().split(' ')[0]}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: endDate ?? DateTime.now(),
                      firstDate: startDate ?? DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        endDate = pickedDate;
                        calculateTotalAmount();
                      });
                    }
                  },
                  child: const Text('Seleccionar Fecha de Fin'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            chartToRun(),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                showExpenseDetails();
              },
              child: const Text('Ver Detalles de Gastos'),
            ),
          ],
        ),
      ),
    );
  }

  void calculateTotalAmount() async {
    if (startDate == null || endDate == null || selectedCategory == null) return;

    final snapshot = await FirebaseFirestore.instance.collection('gastos').get();
    double total = 0.0;

    for (var gasto in snapshot.docs) {
      final categoryId = gasto['categoryId'];
      final amount = gasto['amount'] ?? 0.0;
      final date = (gasto['date'] as Timestamp).toDate();

      if (date.isAfter(startDate!.subtract(const Duration(days: 1))) &&
          date.isBefore(endDate!.add(const Duration(days: 1))) &&
          (selectedCategory == null || categoryId == selectedCategory)) {
        total += amount;
      }
    }

    setState(() {
      totalAmount = total;
    });
  }

  Widget chartToRun() {
    return StreamBuilder<List<DailyExpenseData>>(
      stream: getDailyExpensesData(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final dailyExpenseData = snapshot.data!;

        // Generar la serie de datos para el gráfico por subcategoría
        Map<String, double> categorizedData = {};
        Map<String, double> subcategoryData = {};

        for (var gasto in dailyExpenseData) {
          final categoryId = gasto.categoryId;
          final subcategoryId = gasto.subcategoryId;

          // Sumar por categoría
          categorizedData[categoryId] = (categorizedData[categoryId] ?? 0) + gasto.amount;

          // Sumar por subcategoría
          subcategoryData[subcategoryId] = (subcategoryData[subcategoryId] ?? 0) + gasto.amount;
        }

        List<charts.Series<DailyExpenseData, String>> seriesList = [
          charts.Series<DailyExpenseData, String>(
            id: 'Gastos por Subcategoría',
            colorFn: (_, __) => charts.MaterialPalette.blue.shadeDefault,
            domainFn: (DailyExpenseData data, _) => subcategoryNames[data.subcategoryId] ?? data.subcategoryId,
            measureFn: (DailyExpenseData data, _) => data.amount,
            data: subcategoryData.entries.map((entry) {
              return DailyExpenseData(entry.key, entry.value, entry.key); // Cambia según el ID de categoría real
            }).toList(),
            labelAccessorFn: (DailyExpenseData data, _) => '\$${data.amount.toStringAsFixed(2)}',
          ),
        ];

        return SizedBox(
          height: 300,
          child: charts.BarChart(
            seriesList,
            animate: true,
            barGroupingType: charts.BarGroupingType.grouped,
          ),
        );
      },
    );
  }

  Stream<List<DailyExpenseData>> getDailyExpensesData() async* {
    List<DailyExpenseData> dailyExpenseList = [];

    final snapshot = await FirebaseFirestore.instance.collection('gastos').get();

    for (var gasto in snapshot.docs) {
      final categoryId = gasto['categoryId'];
      final subcategoryId = gasto['subcategoryId']; // Asegúrate de que el campo es correcto
      final amount = gasto['amount'] ?? 0.0;
      final date = (gasto['date'] as Timestamp).toDate();

      if ((startDate == null || date.isAfter(startDate!.subtract(const Duration(days: 1)))) &&
          (endDate == null || date.isBefore(endDate!.add(const Duration(days: 1)))) &&
          (selectedCategory == null || categoryId == selectedCategory)) {
        dailyExpenseList.add(DailyExpenseData(subcategoryId, amount, categoryId));
      }
    }
    yield dailyExpenseList;
  }

  void showExpenseDetails() async {
    if (selectedCategory == null || startDate == null || endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, selecciona una categoría y un rango de fechas.')));
      return;
    }

    final snapshot = await FirebaseFirestore.instance.collection('gastos').get();
    List<DocumentSnapshot> filteredExpenses = [];

    for (var gasto in snapshot.docs) {
      final categoryId = gasto['categoryId'];
      final amount = gasto['amount'] ?? 0.0;
      final date = (gasto['date'] as Timestamp).toDate();

      if (date.isAfter(startDate!.subtract(const Duration(days: 1))) &&
          date.isBefore(endDate!.add(const Duration(days: 1))) &&
          (selectedCategory == null || categoryId == selectedCategory)) {
        filteredExpenses.add(gasto);
      }
    }

    // Obtener los nombres de las subcategorías
    final subcategoryIds = filteredExpenses.map((gasto) => gasto['subcategoryId']).toSet().toList();
    final subcategorySnapshot = await FirebaseFirestore.instance.collection('subcategorias').where(FieldPath.documentId, whereIn: subcategoryIds).get();
    final subcategoryNames = {
      for (var subcategory in subcategorySnapshot.docs) subcategory.id: subcategory['nombre']
    };

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalles de Gastos'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              itemCount: filteredExpenses.length,
              itemBuilder: (context, index) {
                final gasto = filteredExpenses[index];
                final date = (gasto['date'] as Timestamp).toDate();
                final subcategoryName = subcategoryNames[gasto['subcategoryId']] ?? 'Desconocida'; // Obtener el nombre de la subcategoría

                return ListTile(
                  title: Text('Monto: \$${gasto['amount']?.toStringAsFixed(2) ?? '0.00'}'),
                  subtitle: Text('Fecha: ${date.toLocal().toString().split(' ')[0]}\nSubcategoría: $subcategoryName'),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

}

class DailyExpenseData {
  final String subcategoryId;
  final double amount;
  final String categoryId;

  DailyExpenseData(this.subcategoryId, this.amount, this.categoryId);
}
