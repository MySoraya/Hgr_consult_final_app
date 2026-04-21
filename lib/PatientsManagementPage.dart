import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:google_fonts/google_fonts.dart';

class PatientsManagementPage extends StatefulWidget {
  const PatientsManagementPage({super.key});

  @override
  _PatientsManagementPageState createState() => _PatientsManagementPageState();
}

class _PatientsManagementPageState extends State<PatientsManagementPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Stream<QuerySnapshot> _getAppointments(String patientId) {
    return FirebaseFirestore.instance
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .snapshots();
  }

  Future<void> _downloadMedicalRecord(String fileUrl) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Téléchargement : $fileUrl')),
    );
  }

  Future<List<Map<String, dynamic>>> _getMedicalRecords(
      String patientId) async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('medical_records')
          .where('patientId', isEqualTo: patientId)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des dossiers médicaux : $e');
      return [];
    }
  }

  Future<void> _sendMedicalRecord(
      String patientId, String fileName, String filePath) async {
    try {
      final fileRef = FirebaseStorage.instance
          .ref()
          .child('medical_records')
          .child('$patientId/$fileName');
      await fileRef.putFile(File(filePath));

      String fileUrl = await fileRef.getDownloadURL();

      await FirebaseFirestore.instance.collection('medical_records').add({
        'patientId': patientId,
        'fileName': fileName,
        'fileUrl': fileUrl,
        'timestamp': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dossier médical envoyé.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : ${e.toString()}')),
      );
    }
  }

  Future<void> _updateAppointmentStatus(
      BuildContext context, String appointmentId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .update({'status': status});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rendez-vous $status avec succès.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.2,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(100),
                ),
              ),
            ),
          ),
          Column(
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.blue),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: Text(
                  "Gestion des Patients",
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
              _buildSearchBar(),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildPatientsList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 8,
            spreadRadius: 3,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Rechercher un patient...',
          hintStyle: GoogleFonts.poppins(),
          prefixIcon: const Icon(Icons.search, color: Colors.blue),
        ),
        style: GoogleFonts.poppins(),
        onChanged: (value) {
          setState(() {
            _searchQuery = value.trim();
          });
        },
      ),
    );
  }

  Widget _buildPatientsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Patient')
          .snapshots(),
      builder: (context, snapshot) {
        // Gestion des erreurs
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Erreur lors de la récupération des patients : ${snapshot.error}',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          );
        }

        // Chargement en cours
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        // Vérifier si des données existent
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              'Aucun patient trouvé.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          );
        }

        final patients = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Utiliser 'patientName' pour la recherche au lieu de 'patientData'
          final name = data['patientName']?.toString().toLowerCase() ?? '';
          return name.contains(_searchQuery.toLowerCase());
        }).toList();

        if (patients.isEmpty) {
          return Center(
            child: Text(
              'Aucun patient correspond à votre recherche.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 20),
          itemCount: patients.length,
          itemBuilder: (context, index) {
            final patient = patients[index];
            final patientId = patient.id;
            final patientData = patient.data() as Map<String, dynamic>;

            // Vérification des champs avec des valeurs par défaut sécurisées
            final name = patientData['name']?.toString() ?? 'Nom inconnu';
            final email = patientData['email']?.toString() ?? 'Email inconnu';
            final phone =
                patientData['telephone']?.toString() ?? 'Téléphone inconnu';

            return Card(
              margin: const EdgeInsets.only(top: 16),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ExpansionTile(
                title: Text(
                  name,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Email : $email | Téléphone : $phone',
                  style: GoogleFonts.poppins(),
                ),
                children: [
                  _buildAppointmentsList(patientId),
                  _buildMedicalRecordsList(patientId),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAppointmentsList(String patientId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _getAppointments(patientId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final appointments = snapshot.data!.docs;
        if (appointments.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Aucun rendez-vous.',
              style: GoogleFonts.poppins(),
            ),
          );
        }

        return Column(
          children: appointments.map((appointment) {
            final appointmentData = appointment.data() as Map<String, dynamic>;
            final appointmentId = appointment.id;
            final date = appointmentData['date'] ?? 'Inconnue';
            final status = appointmentData['status'] ?? 'En attente';

            Color statusColor = status == 'validé'
                ? Colors.green[100]!
                : (status == 'annulé' ? Colors.red[100]! : Colors.orange[100]!);

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                title: Text(
                  'Date : $date',
                  style: GoogleFonts.poppins(),
                ),
                subtitle: Text(
                  'Statut : $status',
                  style: GoogleFonts.poppins(),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: status == 'validé'
                          ? null
                          : () => _updateAppointmentStatus(
                              context, appointmentId, 'validé'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: Text(
                        'Valider',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: status == 'annulé'
                          ? null
                          : () => _updateAppointmentStatus(
                              context, appointmentId, 'annulé'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: Text(
                        'Annuler',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildMedicalRecordsList(String patientId) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getMedicalRecords(patientId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Aucun dossier médical.',
              style: GoogleFonts.poppins(),
            ),
          );
        }

        final records = snapshot.data!;
        return Column(
          children: records.map((record) {
            return ListTile(
              leading: const Icon(Icons.medical_services, color: Colors.blue),
              title: Text(
                record['fileName'],
                style: GoogleFonts.poppins(),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.download, color: Colors.blue),
                onPressed: () => _downloadMedicalRecord(record['fileUrl']),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
