import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SubCategories extends StatefulWidget {
  const SubCategories({super.key});

  @override
  _SubCategoriesState createState() => _SubCategoriesState();
}

class _SubCategoriesState extends State<SubCategories> {
  String? selectedCategory;
  final TextEditingController _subcategoryController = TextEditingController();

  Stream<QuerySnapshot> getCategories() {
    return FirebaseFirestore.instance.collection('categorias').snapshots();
  }

  Stream<QuerySnapshot> getSubcategories(String categoryId) {
    return FirebaseFirestore.instance
        .collection('subcategorias')
        .where('categoryId', isEqualTo: categoryId)
        .snapshots();
  }

  Future<void> addSubcategory(String name, String categoryId) async {
    await FirebaseFirestore.instance.collection('subcategorias').add({
      'nombre': name,
      'categoryId': categoryId,
    });
    _subcategoryController.clear();
  }

  Future<void> deleteSubcategory(String id) async {
    await FirebaseFirestore.instance.collection('subcategorias').doc(id).delete();
  }

  Future<void> updateSubcategory(String id, String newName) async {
    await FirebaseFirestore.instance.collection('subcategorias').doc(id).update({
      'nombre': newName,
    });
  }

  Future<void> _showEditBottomSheet(BuildContext context, String id, String currentName) async {
    final TextEditingController editController = TextEditingController(text: currentName);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Editar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: editController,
                decoration: InputDecoration(
                  labelText: 'Nuevo nombre',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  final newName = editController.text.trim();
                  if (newName.isNotEmpty) {
                    updateSubcategory(id, newName);
                    Navigator.of(context).pop();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Guardar'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subcategorías'),
        backgroundColor: Colors.indigo,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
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
                    });
                  },
                  isExpanded: true,
                );
              },
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _subcategoryController,
              decoration: InputDecoration(
                labelText: 'Nombre subcategoría',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (value) => setState(() {}),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: selectedCategory != null && _subcategoryController.text.isNotEmpty
                  ? () => addSubcategory(_subcategoryController.text.trim(), selectedCategory!)
                  : null,
              child: const Text('Agregar'),
            ),
            const SizedBox(height: 20),
            selectedCategory != null
                ? Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: getSubcategories(selectedCategory!),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final subcategories = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: subcategories.length,
                    itemBuilder: (context, index) {
                      final subcategory = subcategories[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        child: ListTile(
                          title: Text(subcategory['nombre'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _showEditBottomSheet(context, subcategory.id, subcategory['nombre']),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => deleteSubcategory(subcategory.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            )
                : const Text('Selecciona una categoría'),
          ],
        ),
      ),
    );
  }
}
