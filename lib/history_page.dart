import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  Future<String?> _getUserPhone() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      return userDoc.data()?['telephone'] as String?;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Rendez-vous'),
        backgroundColor: Colors.blue[900],
      ),
      body: FutureBuilder<String?>(
        future:
            _getUserPhone(), // Récupère le numéro de téléphone de l'utilisateur connecté
        builder: (context, phoneSnapshot) {
          if (phoneSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (phoneSnapshot.hasError) {
            return Center(child: Text('Erreur: ${phoneSnapshot.error}'));
          }

          final patientPhone = phoneSnapshot.data;
          if (patientPhone == null || patientPhone.isEmpty) {
            return const Center(child: Text('Numéro de téléphone non trouvé.'));
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('patientId',
                    isEqualTo: patientPhone) // Filtre par numéro de téléphone
                .orderBy('date',
                    descending: true) // Trie du plus récent au plus ancien
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('Aucun rendez-vous trouvé.'));
              }

              final appointments = snapshot.data!.docs;

              return ListView.builder(
                itemCount: appointments.length,
                itemBuilder: (context, index) {
                  final appointment =
                      appointments[index].data() as Map<String, dynamic>;
                  final date = (appointment['date'] as Timestamp).toDate();
                  final patientName =
                      appointment['patientName'] ?? 'Nom inconnu';
                  final specialty =
                      appointment['specialty'] ?? 'Spécialité inconnue';
                  final status = appointment['status'] ?? 'Statut inconnu';
                  final doctorName =
                      appointment['doctorName'] ?? 'Médecin inconnu';
                  final comments =
                      appointment['comments'] ?? 'Aucun commentaire';
                  final statut = appointment['status'] ?? 'Aucun commentaire';

                  return Card(
                    margin:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        patientName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Spécialité: $specialty'),
                          Text('Statut: $status'),
                          Text('Médecin: $doctorName'),
                          Text('Commentaires: $comments'),
                          Text('Statut: $statut'),
                          const SizedBox(height: 4),
                          Text(
                            'Le ${date.toLocal()}',
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      trailing:
                          const Icon(Icons.arrow_forward, color: Colors.blue),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
