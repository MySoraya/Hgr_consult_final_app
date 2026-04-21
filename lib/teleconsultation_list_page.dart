import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:hgr_consult/teleconsultation/waiting_room_page.dart';
import 'package:hgr_consult/teleconsultation_service.dart';

/// Page listant toutes les téléconsultations du patient.
/// Accessible depuis le dashboard patient.
class PatientTeleconsultationPage extends StatelessWidget {
  const PatientTeleconsultationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Mes téléconsultations',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: TeleconsultationService.patientTeleconsultations(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return _EmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final data = docs[i].data();
              final id = docs[i].id;
              return _TeleconsultationCard(
                id: id,
                data: data,
                isDoctor: false,
                currentUserId: user.uid,
              );
            },
          );
        },
      ),
    );
  }
}

/// Page listant toutes les téléconsultations du médecin.
class DoctorTeleconsultationPage extends StatelessWidget {
  const DoctorTeleconsultationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Mes téléconsultations',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
      ),
      body: FutureBuilder<String?>(
        future: _getDoctorId(user.uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final doctorId = snap.data;
          if (doctorId == null) return _EmptyState();

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: TeleconsultationService.doctorTeleconsultations(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) return _EmptyState();

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final data = docs[i].data();
                  final id = docs[i].id;
                  return _TeleconsultationCard(
                    id: id,
                    data: data,
                    isDoctor: true,
                    currentUserId: user.uid,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<String?> _getDoctorId(String uid) async {
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    return doc.data()?['name'] as String?;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CARTE TÉLÉCONSULTATION
// ─────────────────────────────────────────────────────────────────────────────
class _TeleconsultationCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  final bool isDoctor;
  final String currentUserId;

  const _TeleconsultationCard({
    required this.id,
    required this.data,
    required this.isDoctor,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'scheduled';
    final scheduledAt =
        (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final patientName = data['patientName'] as String? ?? '';
    final doctorName = data['doctorName'] as String? ?? '';
    final specialty = data['specialty'] as String? ?? '';

    final isJoinable = status == TeleconsultationStatus.scheduled ||
        status == TeleconsultationStatus.waiting ||
        status == TeleconsultationStatus.interrupted;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0066CC).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.video_call,
                      color: Color(0xFF0066CC), size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDoctor ? 'Patient : $patientName' : 'Dr $doctorName',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                      if (specialty.isNotEmpty)
                        Text(specialty,
                            style: GoogleFonts.poppins(
                                color: Colors.black45, fontSize: 13)),
                    ],
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Date
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: Colors.black38),
                const SizedBox(width: 6),
                Text(
                  DateFormat('dd MMM yyyy – HH:mm', 'fr_FR')
                      .format(scheduledAt),
                  style:
                      GoogleFonts.poppins(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),

            // Notes (si completed)
            if (status == TeleconsultationStatus.completed &&
                data['notes'] != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notes, color: Colors.green, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data['notes'] as String,
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.black54),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Bouton rejoindre
            if (isJoinable) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066CC),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.video_call, color: Colors.white),
                  label: Text(
                    'Rejoindre la consultation',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => _joinConsultation(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _joinConsultation(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaitingRoomPage(
          teleconsultationId: id,
          currentUserId: currentUserId,
          isDoctor: isDoctor,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case TeleconsultationStatus.scheduled:
        color = Colors.blue;
        label = 'Planifié';
        break;
      case TeleconsultationStatus.waiting:
        color = Colors.orange;
        label = 'En attente';
        break;
      case TeleconsultationStatus.ongoing:
        color = Colors.green;
        label = 'En cours';
        break;
      case TeleconsultationStatus.interrupted:
        color = Colors.orange.shade700;
        label = 'Interrompu';
        break;
      case TeleconsultationStatus.completed:
        color = Colors.teal;
        label = 'Terminé';
        break;
      case TeleconsultationStatus.cancelled:
        color = Colors.red;
        label = 'Annulé';
        break;
      default:
        color = Colors.grey;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.video_call_outlined, size: 80, color: Colors.black12),
          const SizedBox(height: 16),
          Text(
            'Aucune téléconsultation',
            style: GoogleFonts.poppins(
                color: Colors.black38,
                fontSize: 16,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
