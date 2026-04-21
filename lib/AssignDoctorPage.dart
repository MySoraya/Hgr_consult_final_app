import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AssignDoctorPage extends StatefulWidget {
  // Déclaration du type du paramètre appointment comme Map
  final Map<String, dynamic> appointment;

  const AssignDoctorPage({super.key, required this.appointment});

  @override
  _AssignDoctorPageState createState() => _AssignDoctorPageState();
}

class _AssignDoctorPageState extends State<AssignDoctorPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? selectedDoctorId; // ID du médecin sélectionné

  // Fonction pour récupérer les médecins depuis Firestore
  Future<List<DocumentSnapshot>> _fetchDoctors() async {
    QuerySnapshot querySnapshot = await _firestore.collection('doctors').get();
    return querySnapshot.docs;
  }

  // Fonction pour attribuer le médecin sélectionné au rendez-vous
  Future<void> _assignDoctor() async {
    if (selectedDoctorId != null) {
      // Mise à jour du rendez-vous avec le médecin attribué
      await _firestore
          .collection('appointment')
          .doc(widget.appointment['id'])
          .update({
        'doctorAssigned': selectedDoctorId,
        'status': 'assigned',
      });
      Navigator.pop(context); // Fermer la page après attribution
    } else {
      // Afficher un message si aucun médecin n'est sélectionné
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un médecin')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Attribuer un Médecin"),
      ),
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: _fetchDoctors(),
        builder: (context, snapshot) {
          // Afficher un indicateur de chargement pendant la récupération des médecins
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Afficher une erreur si quelque chose s'est mal passé
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }
          // Vérifier si des médecins sont disponibles
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Aucun médecin trouvé.'));
          }

          // Liste des médecins récupérés
          final doctors = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Dropdown pour sélectionner un médecin
                DropdownButton<String>(
                  hint: const Text("Sélectionner un médecin"),
                  value: selectedDoctorId,
                  onChanged: (String? newValue) {
                    setState(() {
                      selectedDoctorId =
                          newValue; // Met à jour l'ID du médecin sélectionné
                    });
                  },
                  items: doctors.map((doc) {
                    return DropdownMenuItem<String>(
                      value: doc.id, // L'ID du médecin est utilisé comme valeur
                      child: Text(doc['name']), // Nom du médecin affiché
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                // Bouton pour attribuer le médecin
                ElevatedButton(
                  onPressed: _assignDoctor,
                  child: const Text('Attribuer le médecin'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
