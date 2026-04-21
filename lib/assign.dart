import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AdminAppointmentAssignmentPage extends StatefulWidget {
  const AdminAppointmentAssignmentPage({super.key});

  @override
  _AdminAppointmentAssignmentPageState createState() =>
      _AdminAppointmentAssignmentPageState();
}

class _AdminAppointmentAssignmentPageState
    extends State<AdminAppointmentAssignmentPage> {
  List<QueryDocumentSnapshot> unassignedAppointments = [];
  List<QueryDocumentSnapshot> availableDoctors = [];
  bool isLoading = true;
  String? selectedAppointmentId;
  String? selectedDoctorId;
  Map<String, String> specialtyDoctors = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final appointmentsQuery = await FirebaseFirestore.instance
          .collection('appointments')
          .where('noPreference', isEqualTo: true)
          .where('status', isEqualTo: 'pending')
          .orderBy('date')
          .get();

      final doctorsQuery =
          await FirebaseFirestore.instance.collection('doctors').get();

      final Map<String, String> tempSpecialtyDoctors = {};
      for (var doctor in doctorsQuery.docs) {
        final doctorData = doctor.data() as Map<String, dynamic>;
        if (doctorData.containsKey('specialty')) {
          tempSpecialtyDoctors[doctorData['specialty'] as String] = doctor.id;
        }
      }

      setState(() {
        unassignedAppointments = appointmentsQuery.docs;
        availableDoctors = doctorsQuery.docs;
        specialtyDoctors = tempSpecialtyDoctors;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showSnackBar('Erreur de chargement: ${e.toString()}', Colors.red);
    }
  }

  Future<void> _assignDoctor() async {
    if (selectedAppointmentId == null || selectedDoctorId == null) {
      _showSnackBar(
          'Veuillez sélectionner un rendez-vous et un médecin', Colors.orange);
      return;
    }

    setState(() => isLoading = true);
    try {
      final appointmentRef = FirebaseFirestore.instance
          .collection('appointments')
          .doc(selectedAppointmentId);

      final appointmentSnapshot = await appointmentRef.get();
      final appointmentData =
          appointmentSnapshot.data() as Map<String, dynamic>;
      final doctorDoc = await FirebaseFirestore.instance
          .collection('doctors')
          .doc(selectedDoctorId!)
          .get();

      final doctorData = doctorDoc.data() as Map<String, dynamic>;
      final appointmentDate = (appointmentData['date'] as Timestamp).toDate();
      final formattedDate =
          DateFormat('dd/MM/yyyy à HH:mm').format(appointmentDate);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(appointmentRef, {
          'doctorId': doctorData['telephone'],
          'doctorName': doctorData['name'],
          'noPreference': false,
          'assignedAt': FieldValue.serverTimestamp(),
          'status': 'confirmed',
        });

        transaction.set(
          FirebaseFirestore.instance.collection('notifications').doc(),
          {
            'type': 'appointment_assigned',
            'appointmentId': selectedAppointmentId,
            'patientId': appointmentData['patientId'],
            'doctorId': selectedDoctorId,
            'title': 'Rendez-vous confirmé',
            'message':
                'Dr ${doctorData['name']} a été assigné à votre rendez-vous du $formattedDate',
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
            'metadata': {
              'appointmentDate': appointmentData['date'],
              'specialty': appointmentData['specialty'] ?? 'Généraliste',
              'doctorName': doctorData['name'],
            },
          },
        );
      });

      _showSnackBar('Médecin assigné avec succès', Colors.green);
      _loadData();
    } catch (e) {
      _showSnackBar('Erreur: ${e.toString()}', Colors.red);
    } finally {
      setState(() {
        isLoading = false;
        selectedAppointmentId = null;
        selectedDoctorId = null;
      });
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Assignation des rendez-vous',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(30),
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.15,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(100),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Text('Rendez-vous non assignés',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700)),
                const SizedBox(height: 20),
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : unassignedAppointments.isEmpty
                          ? Center(
                              child: Text('Aucun rendez-vous à assigner',
                                  style: GoogleFonts.poppins(
                                      color: Colors.grey.shade600)),
                            )
                          : ListView.builder(
                              itemCount: unassignedAppointments.length,
                              itemBuilder: (context, index) {
                                final appointment =
                                    unassignedAppointments[index];
                                final data =
                                    appointment.data() as Map<String, dynamic>;
                                final date =
                                    (data['date'] as Timestamp).toDate();
                                final specialty = data.containsKey('specialty')
                                    ? data['specialty'] as String
                                    : 'Généraliste';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 15),
                                  elevation: 3,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                        color: Colors.blue.shade100, width: 1),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.blue.shade50,
                                      child: Icon(Icons.calendar_today,
                                          color: Colors.blue.shade700),
                                    ),
                                    title: Text(
                                      '${data['patientName']}',
                                      style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Spécialité: $specialty',
                                          style:
                                              GoogleFonts.poppins(fontSize: 12),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          DateFormat('dd/MM/yyyy à HH:mm')
                                              .format(date),
                                          style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                    trailing: Radio<String>(
                                      value: appointment.id,
                                      groupValue: selectedAppointmentId,
                                      activeColor: Colors.blue.shade700,
                                      onChanged: (value) {
                                        setState(() {
                                          selectedAppointmentId = value;
                                          if (data.containsKey('specialty') &&
                                              specialtyDoctors.containsKey(
                                                  data['specialty'])) {
                                            selectedDoctorId = specialtyDoctors[
                                                data['specialty']];
                                          }
                                        });
                                      },
                                    ),
                                    onTap: () {
                                      setState(() {
                                        selectedAppointmentId = appointment.id;
                                        if (data.containsKey('specialty') &&
                                            specialtyDoctors.containsKey(
                                                data['specialty'])) {
                                          selectedDoctorId = specialtyDoctors[
                                              data['specialty']];
                                        }
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                ),
                const SizedBox(height: 20),
                if (selectedAppointmentId != null) ...[
                  Text('Sélectionnez un médecin',
                      style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade100),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.05),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedDoctorId,
                      icon: Icon(Icons.arrow_drop_down,
                          color: Colors.blue.shade700),
                      underline: const SizedBox(),
                      items: availableDoctors.map((doctor) {
                        final doctorData =
                            doctor.data() as Map<String, dynamic>;
                        final doctorSpecialty =
                            doctorData.containsKey('specialty')
                                ? doctorData['specialty'] as String
                                : 'Généraliste';
                        return DropdownMenuItem(
                          value: doctor.id,
                          child: Text(
                              'Dr ${doctorData['name']} - $doctorSpecialty',
                              style: GoogleFonts.poppins()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => selectedDoctorId = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 3,
                      ),
                      onPressed: isLoading ? null : _assignDoctor,
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.assignment_turned_in,
                                    size: 20),
                                const SizedBox(width: 10),
                                Text('Confirmer l\'assignation',
                                    style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
