import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class Reports extends StatefulWidget {
  const Reports({super.key});

  @override
  _ReportsState createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  final TextEditingController _amountController = TextEditingController();
  DateTime? selectedStartDate;
  DateTime? selectedEndDate;
  String? selectedCategory;

  Stream<QuerySnapshot> getBudgets() {
    return FirebaseFirestore.instance.collection('presupuestos').snapshots();
  }

  Stream<QuerySnapshot> getCategories() {
    return FirebaseFirestore.instance.collection('categorias').snapshots();
  }

  Stream<double> getTotalSpent(String categoryId) {
    return FirebaseFirestore.instance
        .collection('gastos')
        .where('subcategoryId', isEqualTo: categoryId)
        .snapshots()
        .map((snapshot) {
      double totalSpent = 0.0;
      for (var gasto in snapshot.docs) {
        totalSpent += gasto['monto'] ?? 0.0;
      }
      return totalSpent;
    });
  }
  Future<void> addGasto(String categoryId, double amount) async {
    // Agregar el gasto a Firestore
    await FirebaseFirestore.instance.collection('gastos').add({
      'subcategoryId': categoryId,
      'monto': amount,
    });

    // Actualizar el presupuesto: restar el monto del gasto
    final budgetDoc = await FirebaseFirestore.instance.collection('presupuestos').where('categoryId', isEqualTo: categoryId).get();
    if (budgetDoc.docs.isNotEmpty) {
      await budgetDoc.docs.first.reference.update({
        'amount': FieldValue.increment(-amount), // Restar el monto del presupuesto
      });
    }
  }

  Future<void> addBudget() async {
    if (selectedCategory != null && selectedStartDate != null && selectedEndDate != null) {
      double amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
      await FirebaseFirestore.instance.collection('presupuestos').add({
        'amount': amount,
        'categoryId': selectedCategory,
        'startDate': selectedStartDate,
        'endDate': selectedEndDate,
      });
      _amountController.clear();
      setState(() {
        selectedStartDate = null;
        selectedEndDate = null;
        selectedCategory = null;
      });
    }
  }

  Future<void> deleteBudget(String id) async {
    await FirebaseFirestore.instance.collection('presupuestos').doc(id).delete();
  }

  Future<void> updateBudget(String id) async {
    if (selectedCategory != null && selectedStartDate != null && selectedEndDate != null) {
      double amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
      await FirebaseFirestore.instance.collection('presupuestos').doc(id).update({
        'amount': amount,
        'categoryId': selectedCategory,
        'startDate': selectedStartDate,
        'endDate': selectedEndDate,
      });
      _amountController.clear();
      setState(() {
        selectedStartDate = null;
        selectedEndDate = null;
        selectedCategory = null;
      });
    }
  }

  void showUpdateDialog(String id, double amount, String categoryId, DateTime startDate, DateTime endDate) {
    setState(() {
      _amountController.text = amount.toString();
      selectedCategory = categoryId;
      selectedStartDate = startDate;
      selectedEndDate = endDate;
    });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Actualizar Presupuesto'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _amountController,
                  decoration: const InputDecoration(labelText: 'Monto'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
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
                        });
                      },
                      isExpanded: true,
                    );
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        selectedStartDate == null
                            ? 'Fecha Inicio: No seleccionada'
                            : 'Fecha Inicio: ${DateFormat('yyyy-MM-dd').format(selectedStartDate!)}',
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final datePicked = await showDatePicker(
                          context: context,
                          initialDate: selectedStartDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                        );
                        if (datePicked != null) {
                          setState(() {
                            selectedStartDate = datePicked;
                          });
                        }
                      },
                      child: const Text('Seleccionar Fecha Inicio'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        selectedEndDate == null
                            ? 'Fecha Fin: No seleccionada'
                            : 'Fecha Fin: ${DateFormat('yyyy-MM-dd').format(selectedEndDate!)}',
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final datePicked = await showDatePicker(
                          context: context,
                          initialDate: selectedEndDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                        );
                        if (datePicked != null) {
                          setState(() {
                            selectedEndDate = datePicked;
                          });
                        }
                      },
                      child: const Text('Seleccionar Fecha Fin'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                updateBudget(id);
                Navigator.pop(context);
              },
              child: const Text('Actualizar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Presupuestos'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    selectedStartDate == null
                        ? 'Fecha Inicio: No seleccionada'
                        : 'Fecha Inicio: ${DateFormat('yyyy-MM-dd').format(selectedStartDate!)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final datePicked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (datePicked != null) {
                      setState(() {
                        selectedStartDate = datePicked;
                      });
                    }
                  },
                  child: const Text('Seleccionar Fecha Inicio'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    selectedEndDate == null
                        ? 'Fecha Fin: No seleccionada'
                        : 'Fecha Fin: ${DateFormat('yyyy-MM-dd').format(selectedEndDate!)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final datePicked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (datePicked != null) {
                      setState(() {
                        selectedEndDate = datePicked;
                      });
                    }
                  },
                  child: const Text('Seleccionar Fecha Fin'),
                ),
              ],
            ),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(labelText: 'Monto'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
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
                    });
                  },
                  isExpanded: true,
                );
              },
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: addBudget,
              child: const Text('Agregar Presupuesto'),
            ),
            const SizedBox(height: 20),
            StreamBuilder<QuerySnapshot>(
              stream: getBudgets(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final budgets = snapshot.data!.docs;

                return Expanded(
                  child: ListView.builder(
                    itemCount: budgets.length,
                    itemBuilder: (context, index) {
                      final budget = budgets[index];
                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance.collection('categorias').doc(budget['categoryId']).get(),
                        builder: (context, categorySnapshot) {
                          if (!categorySnapshot.hasData) return const Center(child: CircularProgressIndicator());

                          final category = categorySnapshot.data!;
                          return StreamBuilder<double>(
                            stream: getTotalSpent(category.id),
                            builder: (context, spentSnapshot) {
                              final totalSpent = spentSnapshot.data ?? 0.0;

                              bool isExceeded = totalSpent > budget['amount'];

                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 8.0),
                                child: ListTile(
                                  title: Text('Monto: \$${budget['amount']}'),
                                  subtitle: Text(
                                    'Categoría: ${category['nombre']}\n'
                                        'Total Gastado: \$${totalSpent.toStringAsFixed(2)}\n'
                                        'Fecha Inicio: ${budget['startDate'] != null ? DateFormat('yyyy-MM-dd').format((budget['startDate'] as Timestamp).toDate()) : "No disponible"}\n'
                                        'Fecha Fin: ${budget['endDate'] != null ? DateFormat('yyyy-MM-dd').format((budget['endDate'] as Timestamp).toDate()) : "No disponible"}\n'
                                        '${isExceeded ? "¡Presupuesto excedido!" : "Dentro del presupuesto"}',
                                  ),


                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () {
                                          showUpdateDialog(
                                            budget.id,
                                            budget['amount'],
                                            budget['categoryId'],
                                            (budget['startDate'] as Timestamp).toDate(),
                                            (budget['endDate'] as Timestamp).toDate(),
                                          );
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => deleteBudget(budget.id),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
