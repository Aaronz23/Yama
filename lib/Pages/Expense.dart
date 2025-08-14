import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class Expense extends StatefulWidget {
  const Expense({super.key});

  @override
  _ExpenseState createState() => _ExpenseState();
}

class _ExpenseState extends State<Expense> {
  String? selectedCategory;
  String? selectedSubcategory;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _observationsController = TextEditingController();
  DateTime? selectedDate;

  Stream<QuerySnapshot> getCategories() {
    return FirebaseFirestore.instance.collection('categorias').snapshots();
  }

  Stream<QuerySnapshot> getSubcategories(String categoryId) {
    return FirebaseFirestore.instance
        .collection('subcategorias')
        .where('categoryId', isEqualTo: categoryId)
        .snapshots();
  }

  Stream<double> getTotalSpent(String categoryId) {
    return FirebaseFirestore.instance
        .collection('gastos')
        .where('categoryId', isEqualTo: categoryId)
        .snapshots()
        .map((snapshot) {
      double totalSpent = 0.0;
      for (var gasto in snapshot.docs) {
        totalSpent += gasto['amount'] ?? 0.0;
      }
      return totalSpent;
    });
  }

  Future<void> addExpense(String subcategoryId, double amount) async {
    final subcategorySnapshot = await FirebaseFirestore.instance
        .collection('subcategorias')
        .doc(subcategoryId)
        .get();

    final categoryId = subcategorySnapshot.data()?['categoryId'];
    final categorySnapshot = await FirebaseFirestore.instance
        .collection('categorias')
        .doc(categoryId)
        .get();

    final categoryName = categorySnapshot.data()?['nombre'];

    final totalSpent = await getTotalSpent(categoryId).first;
    final budgetSnapshot = await FirebaseFirestore.instance
        .collection('presupuestos')
        .where('categoryId', isEqualTo: categoryId)
        .get();

    if (budgetSnapshot.docs.isEmpty) {
      showBudgetExceededAlert(0.0, totalSpent + amount);
      return;
    }

    final budgetDoc = budgetSnapshot.docs.first;
    final budgetLimit = budgetDoc['amount'];

    if (totalSpent + amount > budgetLimit) {
      showBudgetExceededAlert(budgetLimit, totalSpent + amount);
      return;
    }

    await FirebaseFirestore.instance.collection('gastos').add({
      'subcategoryId': subcategoryId,
      'amount': amount,
      'date': DateTime.now(),
      'observations': _observationsController.text,
      'categoryId': categoryId,
      'categoryName': categoryName,
    });

    await FirebaseFirestore.instance.collection('presupuestos').doc(budgetDoc.id).update({
      'amount': budgetLimit - amount,
    });

    _amountController.clear();
    _observationsController.clear();
    selectedSubcategory = null;
    selectedDate = null;
  }

  void showBudgetExceededAlert(double budgetLimit, double totalSpent) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Límite de Presupuesto Excedido'),
          content: Text(
              'El total gastado es \$${totalSpent.toStringAsFixed(2)}, '
                  'que excede el límite de presupuesto de \$${budgetLimit.toStringAsFixed(2)} para esta categoría.'),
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

  Future<void> editExpense(String id, double amount, String subcategoryId, String observations, DateTime date) async {
    await FirebaseFirestore.instance.collection('gastos').doc(id).update({
      'amount': amount,
      'subcategoryId': subcategoryId,
      'observations': observations,
      'date': date,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Gasto'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: getCategories(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final categories = snapshot.data!.docs;

                  return DropdownButton<String>(
                    hint: const Text('Seleccionar categoría'),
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
                        selectedSubcategory = null;
                      });
                    },
                    isExpanded: true,
                  );
                },
              ),
              const SizedBox(height: 20),
              selectedCategory != null
                  ? StreamBuilder<QuerySnapshot>(
                stream: getSubcategories(selectedCategory!),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final subcategories = snapshot.data!.docs;

                  return DropdownButton<String>(
                    hint: const Text('Seleccionar subcategoría'),
                    value: selectedSubcategory,
                    items: subcategories.map((subcategory) {
                      return DropdownMenuItem<String>(
                        value: subcategory.id,
                        child: Text(subcategory['nombre']),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        selectedSubcategory = newValue;
                      });
                    },
                    isExpanded: true,
                  );
                },
              )
                  : const Text('Selecciona una categoría'),
              const SizedBox(height: 20),
              selectedCategory != null
                  ? StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('presupuestos')
                    .where('categoryId', isEqualTo: selectedCategory)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Text('No hay presupuesto para esta categoría');
                  }
                  final budgetData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
                  final budgetLimit = budgetData['amount'] ?? 0.0;

                  return Text('Límite de Presupuesto: \$${budgetLimit.toStringAsFixed(2)}');
                },
              )
                  : Container(),
              const SizedBox(height: 20),
              TextField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Monto'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _observationsController,
                decoration: const InputDecoration(labelText: 'Observaciones'),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(selectedDate == null
                      ? 'Fecha: No seleccionada'
                      : 'Fecha: ${DateFormat('yyyy-MM-dd').format(selectedDate!)}'),
                  ElevatedButton(
                    onPressed: () async {
                      final DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate: selectedDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2101),
                      );
                      if (pickedDate != null) {
                        setState(() {
                          selectedDate = pickedDate;
                        });
                      }
                    },
                    child: const Text('Seleccionar Fecha'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              selectedSubcategory != null
                  ? StreamBuilder<double>(
                stream: getTotalSpent(selectedCategory!),
                builder: (context, snapshot) {
                  final totalSpent = snapshot.data ?? 0.0;
                  return Text('Total gastado: \$${totalSpent.toStringAsFixed(2)}');
                },
              )
                  : Container(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  final amount = double.tryParse(_amountController.text.trim());
                  if (amount != null && selectedSubcategory != null) {
                    addExpense(selectedSubcategory!, amount);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Por favor, ingrese un monto válido y seleccione una subcategoría.'),
                    ));
                  }
                },
                child: const Text('Agregar Gasto'),
              ),
              const SizedBox(height: 20),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('gastos').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  final gastos = snapshot.data!.docs;

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: gastos.length,
                    itemBuilder: (context, index) {
                      final gasto = gastos[index];

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        child: ListTile(
                          title: Text(gasto['categoryName']), // Aquí usas categoryName en lugar de categoryId
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FutureBuilder<DocumentSnapshot>(
                                future: FirebaseFirestore.instance.collection('subcategorias').doc(gasto['subcategoryId']).get(),
                                builder: (context, subcategorySnapshot) {
                                  if (!subcategorySnapshot.hasData) return Container();

                                  final subcategoryData = subcategorySnapshot.data!.data() as Map<String, dynamic>;

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Subcategoría: ${subcategoryData['nombre']}'),
                                      Text('Monto: \$${gasto['amount'].toStringAsFixed(2)}'),
                                      Text('Fecha: ${DateFormat('yyyy-MM-dd').format(gasto['date'].toDate())}'),
                                      Text('Observaciones: ${gasto['observations']}'),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () {
                                  // Tu código para editar el gasto...
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  await FirebaseFirestore.instance.collection('gastos').doc(gasto.id).delete();
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

            ],
          ),
        ),
      ),
    );
  }
}
