import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DepartmentsManagementPage extends StatefulWidget {
  const DepartmentsManagementPage({super.key});

  @override
  _DepartmentsManagementPageState createState() =>
      _DepartmentsManagementPageState();
}

class _DepartmentsManagementPageState extends State<DepartmentsManagementPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _departmentNameController =
      TextEditingController();
  String? _selectedDepartmentId;

  @override
  void dispose() {
    _departmentNameController.dispose();
    super.dispose();
  }

  // Ajouter ou mettre à jour un département
  Future<void> _addOrUpdateDepartment() async {
    final String departmentName = _departmentNameController.text.trim();

    if (departmentName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom du département est requis')),
      );
      return;
    }

    try {
      if (_selectedDepartmentId == null) {
        // Ajouter un nouveau département
        await _firestore.collection('departments').add({
          'name': departmentName,
          'createdAt': Timestamp.now(),
        });
      } else {
        // Mettre à jour un département existant
        await _firestore
            .collection('departments')
            .doc(_selectedDepartmentId)
            .update({
          'name': departmentName,
          'updatedAt': Timestamp.now(),
        });
      }

      // Réinitialiser le formulaire
      _departmentNameController.clear();
      setState(() {
        _selectedDepartmentId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_selectedDepartmentId == null
              ? 'Département ajouté avec succès'
              : 'Département mis à jour avec succès'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  // Supprimer un département
  Future<void> _deleteDepartment(String departmentId) async {
    try {
      await _firestore.collection('departments').doc(departmentId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Département supprimé avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  // Afficher le formulaire pour ajouter ou modifier un département
  void _showDepartmentForm({String? departmentId, String? departmentName}) {
    _departmentNameController.text = departmentName ?? '';
    _selectedDepartmentId = departmentId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 16,
            left: 16,
            right: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedDepartmentId == null
                    ? 'Ajouter un département'
                    : 'Modifier le département',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _departmentNameController,
                decoration: const InputDecoration(
                  labelText: 'Nom du département',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _addOrUpdateDepartment,
                child: Text(_selectedDepartmentId == null ? 'Ajouter' : 'Mettre à jour'),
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
        title: const Text('Gestion des Départements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showDepartmentForm(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('departments').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Aucun département trouvé'));
          }

          final departments = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: departments.length,
            itemBuilder: (context, index) {
              final department = departments[index];
              final departmentId = department.id;
              final departmentName = department['name'] as String;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  title: Text(departmentName),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showDepartmentForm(
                          departmentId: departmentId,
                          departmentName: departmentName,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteDepartment(departmentId),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}