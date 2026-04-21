import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class SpecialtiesManagementPage extends StatefulWidget {
  const SpecialtiesManagementPage({super.key});

  @override
  _SpecialtiesManagementPageState createState() =>
      _SpecialtiesManagementPageState();
}

class _SpecialtiesManagementPageState extends State<SpecialtiesManagementPage> {
  String? selectedDepartment;
  bool isLoading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _addSpecialty(String departmentId) {
    TextEditingController specialtyController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Ajouter une spécialité"),
          content: TextField(
            controller: specialtyController,
            decoration:
            const InputDecoration(labelText: "Nom de la spécialité"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (specialtyController.text.isNotEmpty) {
                  setState(() {
                    isLoading = true;
                  });

                  // Ajouter la spécialité dans la collection `specialties`
                  await _firestore.collection("specialties").add({
                    "name": specialtyController.text,
                    "departmentId": departmentId, // Lier la spécialité au département
                    "createdAt": FieldValue.serverTimestamp(), // Ajouter un timestamp
                  }).then((_) {
                    setState(() {
                      isLoading = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Spécialité ajoutée")));
                    Navigator.pop(context); // Fermer la boîte de dialogue
                  }).catchError((e) {
                    setState(() {
                      isLoading = false;
                    });
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text("Erreur: $e")));
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          "Le nom de la spécialité ne peut pas être vide")));
                }
              },
              child: isLoading
                  ? const CircularProgressIndicator(
                color: Colors.white,
              )
                  : const Text("Ajouter"),
            ),
          ],
        );
      },
    );
  }

  String formatDate(Timestamp timestamp) {
    var date = timestamp.toDate();
    return DateFormat('d MMM yyyy, HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestion des Spécialités"),
        backgroundColor: Colors.indigoAccent,
        elevation: 10.0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (selectedDepartment == null) ...[
              const Text(
                "Sélectionnez un département",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore.collection("departments").snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    var departments = snapshot.data!.docs;

                    return ListView(
                      children: departments.map((doc) {
                        return Card(
                          elevation: 4,
                          child: ListTile(
                            leading:
                            const Icon(Icons.apartment, color: Colors.blue),
                            title: Text(doc["name"]),
                            onTap: () {
                              setState(() {
                                selectedDepartment = doc.id;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Département : $selectedDepartment",
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        selectedDepartment = null;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection("specialties")
                      .where("departmentId", isEqualTo: selectedDepartment)
                      .orderBy("createdAt", descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text("Erreur: ${snapshot.error}"));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("Aucune spécialité trouvée"));
                    }

                    var specialties = snapshot.data!.docs;

                    return ListView(
                      children: specialties.map((doc) {
                        var data = doc.data() as Map<String, dynamic>;
                        var rawDate = data["createdAt"];
                        DateTime? createdAt;

                        if (rawDate is Timestamp) {
                          createdAt = rawDate.toDate();
                        }

                        return Card(
                          elevation: 4,
                          child: ListTile(
                            leading: const Icon(Icons.local_hospital,
                                color: Colors.blue),
                            title: Text(data["name"]),
                            subtitle: createdAt != null
                                ? Text("Ajouté le : ${formatDate(rawDate)}")
                                : const Text("Date inconnue"),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => _addSpecialty(selectedDepartment!),
                icon: const Icon(Icons.add),
                label: const Text("Ajouter une spécialité"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding:
                  const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}