import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class AllAppointmentsPage extends StatefulWidget {
  const AllAppointmentsPage({super.key});

  @override
  _AllAppointmentsPageState createState() => _AllAppointmentsPageState();
}

class _AllAppointmentsPageState extends State<AllAppointmentsPage> {
  String? _selectedSpecialty;
  List<String> _specialties = [];
  bool _isLoadingSpecialties = true;

  @override
  void initState() {
    super.initState();
    _fetchSpecialties();
  }

  Future<void> _fetchSpecialties() async {
    try {
      final specialtyQuery =
          await FirebaseFirestore.instance.collection('specialties').get();

      final List<String> specialtyList = specialtyQuery.docs
          .map((doc) => doc['name'] as String)
          .toSet()
          .toList();

      setState(() {
        _specialties = ['Toutes spécialités']..addAll(specialtyList);
        _isLoadingSpecialties = false;
      });
    } catch (e) {
      _showSnackBar(
          'Erreur lors de la récupération des spécialités.', Colors.red);
      setState(() => _isLoadingSpecialties = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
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
                  "Tous les Rendez-vous",
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
              _buildSpecialtyFilter(),
              Expanded(child: _buildAppointmentsList()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialtyFilter() {
    if (_isLoadingSpecialties) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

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
      child: DropdownButtonFormField<String>(
        value: _selectedSpecialty,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.medical_services, color: Colors.blue),
        ),
        hint: Text('Filtrer par spécialité', style: GoogleFonts.poppins()),
        items: _specialties.map((specialty) {
          return DropdownMenuItem(
            value: specialty == 'Toutes spécialités' ? null : specialty,
            child: Text(specialty, style: GoogleFonts.poppins()),
          );
        }).toList(),
        onChanged: (value) {
          setState(() => _selectedSpecialty = value);
        },
      ),
    );
  }

  Widget _buildAppointmentsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _selectedSpecialty == null
          ? FirebaseFirestore.instance
              .collection('appointments')
              .orderBy('date', descending: true)
              .snapshots()
          : FirebaseFirestore.instance
              .collection('appointments')
              .where('specialty', isEqualTo: _selectedSpecialty)
              .orderBy('date', descending: true)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Erreur: ${snapshot.error}',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              'Aucun rendez-vous trouvé.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          );
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final appointment =
                  snapshot.data!.docs[index].data() as Map<String, dynamic>;
              return _buildAppointmentCard(appointment);
            },
          ),
        );
      },
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> appointment) {
    final date = (appointment['date'] as Timestamp).toDate();
    final patientName = appointment['patientName'] ?? 'Nom inconnu';
    final specialty = appointment['specialty'] ?? 'Spécialité inconnue';
    final status = appointment['status'] ?? 'Statut inconnu';
    final doctorName = appointment['doctorName'] ?? 'Médecin inconnu';
    final comments = appointment['comments'] ?? 'Aucun commentaire';

    return Card(
      margin: const EdgeInsets.only(top: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  patientName,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.poppins(
                      color: Colors.blue,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.medical_services, 'Spécialité', specialty),
            _buildDetailRow(Icons.person, 'Médecin', doctorName),
            if (comments.isNotEmpty && comments != 'Aucun commentaire')
              _buildDetailRow(Icons.comment, 'Commentaires', comments),
            const SizedBox(height: 8),
            _buildDetailRow(
                Icons.calendar_today, 'Date', 'Le ${date.toLocal()}'),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Text(
            '$label : ',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(),
            ),
          ),
        ],
      ),
    );
  }
}
