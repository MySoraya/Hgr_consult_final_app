import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final Map<String, bool> _appointmentActions = {};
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

  // Fonction pour valider un rendez-vous
  Future<void> _validateAppointment(String appointmentId) async {
    setState(() {
      _appointmentActions[appointmentId] = true;
    });
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(appointmentId)
        .update({'status': 'validé'});
  }

  // Fonction pour refuser un rendez-vous
  Future<void> _rejectAppointment(String appointmentId) async {
    setState(() {
      _appointmentActions[appointmentId] = true;
    });
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(appointmentId)
        .update({'status': 'refusé'});
  }

  // Fonction pour reporter un rendez-vous
  Future<void> _rescheduleAppointment(
      BuildContext context, String appointmentId) async {
    final newDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );

    if (newDate != null) {
      final newTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (newTime != null) {
        final newDateTime = DateTime(
          newDate.year,
          newDate.month,
          newDate.day,
          newTime.hour,
          newTime.minute,
        );

        await FirebaseFirestore.instance
            .collection('appointments')
            .doc(appointmentId)
            .update({
          'date': newDateTime,
          'status': 'reporté',
        });
      }
    }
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

          final doctorPhone = phoneSnapshot.data;
          if (doctorPhone == null || doctorPhone.isEmpty) {
            return const Center(child: Text('Numéro de téléphone non trouvé.'));
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('doctorId', isEqualTo: doctorPhone) // Filtre uniquement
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

              // Triez les résultats localement
              final appointments = snapshot.data!.docs;
              appointments.sort((a, b) {
                final dateA = (a['date'] as Timestamp).toDate();
                final dateB = (b['date'] as Timestamp).toDate();
                return dateB.compareTo(dateA); // Tri descendant
              });

              return ListView.builder(
                itemCount: appointments.length,
                itemBuilder: (context, index) {
                  final appointment =
                      appointments[index].data() as Map<String, dynamic>;
                  final appointmentId =
                      appointments[index].id; // ID du rendez-vous
                  final date = (appointment['date'] as Timestamp).toDate();
                  final patientName =
                      appointment['patientName'] ?? 'Nom inconnu';
                  final specialty =
                      appointment['specialty'] ?? 'Spécialité inconnue';
                  final status = appointment['status'] ?? 'Statut inconnu';

                  final comments =
                      appointment['comments'] ?? 'Aucun commentaire';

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
                          Text('Commentaires: $comments'),
                          const SizedBox(height: 4),
                          Text(
                            'Le ${date.toLocal()}',
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_appointmentActions[appointmentId] == null ||
                              _appointmentActions[appointmentId] == 'validated')
                            IconButton(
                              icon:
                                  const Icon(Icons.check, color: Colors.green),
                              onPressed: () {
                                _validateAppointment(appointmentId);
                                setState(() {
                                  _appointmentActions[appointmentId] =
                                      'validé' as bool;
                                });
                              },
                            ),
                          if (_appointmentActions[appointmentId] == null ||
                              _appointmentActions[appointmentId] == 'refusé')
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () {
                                _rejectAppointment(appointmentId);
                                setState(() {
                                  _appointmentActions[appointmentId] =
                                      'refusé' as bool;
                                });
                              },
                            ),
                          IconButton(
                            icon: const Icon(Icons.schedule,
                                color: Colors.orange),
                            onPressed: () =>
                                _rescheduleAppointment(context, appointmentId),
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
  }
}
