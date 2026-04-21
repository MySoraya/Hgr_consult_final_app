import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DoctorSearchPage extends StatefulWidget {
  const DoctorSearchPage({super.key});

  @override
  _DoctorSearchPageState createState() => _DoctorSearchPageState();
}

class _DoctorSearchPageState extends State<DoctorSearchPage> {
  TextEditingController searchController = TextEditingController();
  bool isLoading = false;
  List<Map<String, dynamic>> doctors = [];
  List<Map<String, dynamic>> filteredDoctors = [];

  @override
  void initState() {
    super.initState();
    fetchDoctors();
  }

  Future<void> fetchDoctors() async {
    setState(() {
      isLoading = true;
    });
    try {
      final QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Doctor')
          .where('isAvailable',
              isEqualTo: true) // Filtre les médecins disponibles
          .get();

      final List<Map<String, dynamic>> loadedDoctors =
          querySnapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'name': doc['name'],
          'isAvailable': doc['isAvailable'],
        };
      }).toList();

      setState(() {
        doctors = loadedDoctors;
        filteredDoctors = loadedDoctors;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la récupération des médecins : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _searchDoctors(String query) {
    setState(() {
      filteredDoctors = doctors
          .where((doctor) =>
              doctor['name'].toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> bookAppointment(String doctorId) async {
    final String patientId =
        'example_patient_id'; // Remplacez par l'ID réel du patient

    try {
      await FirebaseFirestore.instance.collection('appointments').add({
        'patientId': patientId,
        'doctorId': doctorId,
        'date': DateTime.now(),
        'status': 'pending', // Statut du rendez-vous
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rendez-vous pris avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recherche de Médecins')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: 'Rechercher un médecin',
                border: OutlineInputBorder(),
              ),
              onChanged:
                  _searchDoctors, // Appelé lorsqu'il y a une modification dans le champ de recherche
            ),
          ),
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredDoctors.isEmpty
                  ? const Center(child: Text('Aucun médecin disponible.'))
                  : Expanded(
                      child: ListView.builder(
                        itemCount: filteredDoctors.length,
                        itemBuilder: (context, index) {
                          final doctor = filteredDoctors[index];
                          return ListTile(
                            title: Text(doctor['name']),
                            subtitle: Text(
                              doctor['isAvailable']
                                  ? 'Disponible'
                                  : 'Indisponible',
                            ),
                            trailing: ElevatedButton(
                              onPressed: () {
                                bookAppointment(doctor['id']);
                              },
                              child: const Text('Prendre Rendez-vous'),
                            ),
                          );
                        },
                      ),
                    ),
        ],
      ),
    );
  }
}
