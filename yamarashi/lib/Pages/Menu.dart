import 'package:flutter/material.dart';
import 'package:yamarashi/Pages/Categories.dart';
import 'package:yamarashi/Pages/Expense.dart';
import 'package:yamarashi/Pages/GraphCakeExpense.dart';
import 'package:yamarashi/Pages/Graphs.dart';
import 'package:yamarashi/Pages/RegisterUser.dart';
import 'package:yamarashi/Pages/Reports.dart';
import 'package:yamarashi/Pages/SubCategories.dart';
import 'login.dart';

class Menu extends StatelessWidget {
  const Menu({super.key});

  Future<DateTime?> _selectDate(BuildContext context, String title) async {
    DateTime? selectedDate = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      helpText: title,
    );

    return picked;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inicio'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                'Menú',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Iniciar sesión'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Login()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_add),
              title: const Text('Registrarse'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RegisterUser()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text('Categorías'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Categories()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder),
              title: const Text('SubCategorías'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SubCategories()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Gastos'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Expense()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.monetization_on),
              title: const Text('Presupuestos'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Reports()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.assessment),
              title: const Text('Gráfica categorias y gastos'),
              onTap: () async {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const Graphs(), // Sin parámetros
                  ),
                );
              },
            ),

            ListTile(
              leading: const Icon(Icons.assessment),
              title: const Text('Gráfica pastel categoría'),
              onTap: () async {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const GraphCakeExpense(), // Usa el método de fábrica
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: const Center(
        child: Text(
          'Bienvenido a la Pantalla de Inicio',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
