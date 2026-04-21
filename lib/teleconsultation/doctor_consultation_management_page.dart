import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/teleconsultation/waiting_room_page.dart';

class DoctorConsultationManagementPage extends StatelessWidget {
  final String teleconsultationId;
  final String channelName;
  final String patientName;
  final String doctorName;
  final DateTime scheduledAt;

  const DoctorConsultationManagementPage({
    super.key,
    required this.teleconsultationId,
    required this.channelName,
    required this.patientName,
    required this.doctorName,
    required this.scheduledAt,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        title: Text(
          'Gestion téléconsultation',
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Patient: $patientName', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text('Médecin: Dr $doctorName', style: GoogleFonts.poppins()),
                const SizedBox(height: 8),
                Text('Canal: $channelName', style: GoogleFonts.poppins()),
                const SizedBox(height: 8),
                Text('Date prévue: $scheduledAt', style: GoogleFonts.poppins()),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0066CC)),
                    onPressed: () {
                      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WaitingRoomPage(
                            teleconsultationId: teleconsultationId,
                            currentUserId: uid,
                            isDoctor: true,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.video_call, color: Colors.white),
                    label: Text(
                      'Rejoindre la salle d\'attente',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
