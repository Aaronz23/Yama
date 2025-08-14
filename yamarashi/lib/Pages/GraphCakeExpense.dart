import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class GraphCakeExpense extends StatefulWidget {
  const GraphCakeExpense({super.key});

  @override
  _GraphCakeExpenseState createState() => _GraphCakeExpenseState();
}

class _GraphCakeExpenseState extends State<GraphCakeExpense> {
  DateTime? startDate;
  DateTime? endDate;
  String? selectedCategory;
  double totalAmount = 0.0;
  List<DocumentSnapshot> categories = [];

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    final snapshot = await FirebaseFirestore.instance.collection('categorias').get();
    setState(() {
      categories = snapshot.docs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gráfica Pastel de Gastos'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButton<String>(
              hint: const Text('Seleccionar Categoría'),
              value: selectedCategory,
              items: categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category.id,
                  child: Text(category['nombre']),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  selectedCategory = newValue;
                  totalAmount = 0.0;
                  calculateTotalAmount();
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
    if (selectedCategory == null || startDate == null || endDate == null) return;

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
    return StreamBuilder<Map<String, double>>(
      stream: getSubcategoryExpensesData(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final subcategoryData = snapshot.data!;
        List<PieChartSectionData> pieChartSections = [];

        subcategoryData.forEach((subcategory, amount) {
          pieChartSections.add(PieChartSectionData(
            value: amount,
            title: '$subcategory\n${amount.toStringAsFixed(2)}',
            color: Colors.primaries[pieChartSections.length % Colors.primaries.length],
            radius: 60,
          ));
        });

        return SizedBox(
          height: 300,
          child: PieChart(
            PieChartData(
              sections: pieChartSections,
              centerSpaceRadius: 40,
            ),
          ),
        );
      },
    );
  }

  Stream<Map<String, double>> getSubcategoryExpensesData() async* {
    Map<String, double> subcategoryTotals = {};
    Map<String, String> subcategoryNames = {};

    // Obtén todos los gastos
    final snapshot = await FirebaseFirestore.instance.collection('gastos').get();

    // Obtén los IDs de subcategorías
    final subcategoryIds = snapshot.docs.map((gasto) => gasto['subcategoryId']).toSet().toList();

    // Obtener los nombres de las subcategorías
    final subcategorySnapshot = await FirebaseFirestore.instance.collection('subcategorias').where(FieldPath.documentId, whereIn: subcategoryIds).get();
    for (var subcategory in subcategorySnapshot.docs) {
      subcategoryNames[subcategory.id] = subcategory['nombre'];
    }

    // Calcula los totales por subcategoría
    for (var gasto in snapshot.docs) {
      final categoryId = gasto['categoryId'];
      final amount = gasto['amount'] ?? 0.0;
      final date = (gasto['date'] as Timestamp).toDate();

      if ((startDate == null || date.isAfter(startDate!.subtract(const Duration(days: 1)))) &&
          (endDate == null || date.isBefore(endDate!.add(const Duration(days: 1)))) &&
          (selectedCategory == null || categoryId == selectedCategory)) {

        String subcategoryId = gasto['subcategoryId'];
        String subcategoryName = subcategoryNames[subcategoryId] ?? 'Desconocida';

        subcategoryTotals[subcategoryName] = (subcategoryTotals[subcategoryName] ?? 0.0) + amount;
      }
    }

    yield subcategoryTotals;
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
          categoryId == selectedCategory) {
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
                final subcategoryName = subcategoryNames[gasto['subcategoryId']] ?? 'Desconocida';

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
  final String date;
  final double amount;

  DailyExpenseData(this.date, this.amount);
}
