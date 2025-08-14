import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Categories extends StatefulWidget {
  const Categories({super.key});

  @override
  _CategoriesState createState() => _CategoriesState();
}

class _CategoriesState extends State<Categories> {
  final TextEditingController _controladorCategoria = TextEditingController();

  // Función para crear una categoría
  Future<void> crearCategoria(String nombreCategoria) async {
    CollectionReference categorias = FirebaseFirestore.instance.collection('categorias');
    return categorias
        .add({'nombre': nombreCategoria})
        .then((value) => print("Categoría Añadida"))
        .catchError((error) => print("Fallo al añadir categoría: $error"));
  }

  // Función para actualizar una categoría
  Future<void> actualizarCategoria(String idCategoria, String nuevoNombre) {
    return FirebaseFirestore.instance
        .collection('categorias')
        .doc(idCategoria)
        .update({'nombre': nuevoNombre})
        .then((value) => print("Categoría Actualizada"))
        .catchError((error) => print("Fallo al actualizar categoría: $error"));
  }

  // Función para eliminar una categoría
  Future<void> eliminarCategoria(String idCategoria) {
    return FirebaseFirestore.instance
        .collection('categorias')
        .doc(idCategoria)
        .delete()
        .then((value) => print("Categoría Eliminada"))
        .catchError((error) => print("Fallo al eliminar categoría: $error"));
  }

  // Mostrar diálogo para editar una categoría
  void mostrarDialogoEditar(BuildContext context, String idCategoria, String nombreActual) {
    TextEditingController controlador = TextEditingController(text: nombreActual);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Editar Categoría"),
          content: TextField(
            controller: controlador,
            decoration: const InputDecoration(labelText: "Nuevo nombre"),
          ),
          actions: [
            ElevatedButton(
              child: const Text("Cancelar"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: const Text("Guardar"),
              onPressed: () {
                actualizarCategoria(idCategoria, controlador.text);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // Widget para la lista de categorías utilizando StreamBuilder y ListView
  Widget listaCategorias() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('categorias').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          children: snapshot.data!.docs.map((documento) {
            return ListTile(
              title: Text(documento['nombre']),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () {
                  eliminarCategoria(documento.id);
                },
              ),
              onTap: () {
                mostrarDialogoEditar(context, documento.id, documento['nombre']);
              },
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("CRUD Categorías"),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _controladorCategoria,
              decoration: InputDecoration(
                labelText: "Nueva Categoría",
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    if (_controladorCategoria.text.isNotEmpty) {
                      crearCategoria(_controladorCategoria.text);
                      _controladorCategoria.clear();
                    }
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: listaCategorias(),
          ),
        ],
      ),
    );
  }
}
