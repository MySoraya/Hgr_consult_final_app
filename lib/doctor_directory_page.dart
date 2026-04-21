import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hgr_consult/message_detail_page.dart';

class DoctorDirectoryPage extends StatefulWidget {
  const DoctorDirectoryPage({Key? key}) : super(key: key);

  @override
  _DoctorDirectoryPageState createState() => _DoctorDirectoryPageState();
}

class _DoctorDirectoryPageState extends State<DoctorDirectoryPage> {
  String? selectedSpecialty;
  List<String> specialties = [
    'Tous',
    'Choisir une spécialité'
  ]; // Ajout de "Tous"

  @override
  void initState() {
    super.initState();
    _fetchSpecialties();
  }

  Future<void> _fetchSpecialties() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('specialties').get();
      setState(() {
        specialties.addAll(snapshot.docs
            .where((doc) => doc.data().containsKey('name'))
            .map((doc) => doc.data()['name'] as String)
            .toList());
      });
    } catch (e) {
      print("Erreur lors de la récupération des spécialités : $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Répertoire des Médecins"),
        backgroundColor: Colors.blue[900],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButton<String>(
              value: selectedSpecialty,
              hint: const Text("Choisir une spécialité"),
              onChanged: (String? newValue) {
                setState(() {
                  selectedSpecialty = newValue;
                });
              },
              items: specialties.map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: selectedSpecialty == null ||
                    selectedSpecialty == 'Choisir une spécialité'
                ? const Center(
                    child: Text("Veuillez sélectionner une spécialité"))
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('doctors')
                        .snapshots(), // Récupère tous les médecins
                    builder: (context, doctorsSnapshot) {
                      if (selectedSpecialty != 'Tous') {
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('doctors')
                              .where('specialty', isEqualTo: selectedSpecialty)
                              .snapshots(),
                          builder: (context, doctorsSnapshot) {
                            return _buildDoctorList(context, doctorsSnapshot);
                          },
                        );
                      } else {
                        return _buildDoctorList(context, doctorsSnapshot);
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorList(
      BuildContext context, AsyncSnapshot<QuerySnapshot> doctorsSnapshot) {
    if (doctorsSnapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    if (doctorsSnapshot.hasError) {
      return Center(child: Text("Erreur: ${doctorsSnapshot.error}"));
    }

    if (!doctorsSnapshot.hasData || doctorsSnapshot.data!.docs.isEmpty) {
      return const Center(
          child: Text("Aucun médecin trouvé pour cette spécialité."));
    }

    final doctors = doctorsSnapshot.data!.docs
        .cast<QueryDocumentSnapshot<Map<String, dynamic>>>();

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: doctors.length,
      itemBuilder: (context, index) {
        final doctor = doctors[index].data();

        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 16.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16.0),
            leading: const Icon(Icons.person, size: 40, color: Colors.blue),
            title: Text(
              doctor['name'] ?? 'Non spécifié',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text("Email: ${doctor['email'] ?? 'Non spécifié'}"),
                const SizedBox(height: 4),
                Text("Téléphone: ${doctor['telephone'] ?? 'Non spécifié'}"),
                const SizedBox(height: 4),
                Text("spécialité: ${doctor['specialty'] ?? 'Non spécifié'}"),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.message, color: Colors.blue),
              onPressed: () {
                _sendMessage(context, doctor['email']);
              },
            ),
          ),
        );
      },
    );
  }

  void _sendMessage(BuildContext context, String email) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Envoyer un message"),
          content: Text("Voulez-vous envoyer un message à $email ?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Annuler"),
            ),
            TextButton(
              onPressed: () {
                // Logique pour envoyer un message
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MessageDetailPage(
                      email: email,
                      receiverId: '',
                      receiverName: '',
                    ),
                  ),
                );
              },
              child: const Text("Envoyer"),
            ),
          ],
        );
      },
    );
  }
}
