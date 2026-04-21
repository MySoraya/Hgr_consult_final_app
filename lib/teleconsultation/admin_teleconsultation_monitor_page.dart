import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/teleconsultation_service.dart';
import '../models/teleconsultation.dart';

class AdminTeleconsultationMonitorPage extends StatefulWidget {
  const AdminTeleconsultationMonitorPage({super.key});

  @override
  State<AdminTeleconsultationMonitorPage> createState() =>
      _AdminTeleconsultationMonitorPageState();
}

class _AdminTeleconsultationMonitorPageState
    extends State<AdminTeleconsultationMonitorPage> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Utilisateur non connecté')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Monitor - Téléconsultations',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('teleconsultations')
            .where('status', whereIn: [
              TeleconsultationStatus.scheduled.name,
              TeleconsultationStatus.waiting.name,
              TeleconsultationStatus.ongoing.name,
              TeleconsultationStatus.interrupted.name,
            ])
            .orderBy('scheduledAt', descending: true)
            .snapshots()
            .cast<QuerySnapshot<Map<String, dynamic>>>(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return _EmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data = docs[i].data();
              final id = docs[i].id;
              return _ActiveTeleconsultationCard(
                id: id,
                data: data,
                adminId: user.uid,
              );
            },
          );
        },
      ),
    );
  }
}

class _ActiveTeleconsultationCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  final String adminId;

  const _ActiveTeleconsultationCard({
    required this.id,
    required this.data,
    required this.adminId,
  });

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'scheduled';
    final scheduledAt =
        (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final patientName = data['patientName'] as String? ?? '';
    final doctorName = data['doctorName'] as String? ?? '';
    final specialty = data['specialty'] as String? ?? '';
    final patientJoined = data['patientJoinedAt'] != null;
    final doctorJoined = data['doctorJoinedAt'] != null;
    final roles = data['roles'] as Map<String, dynamic>? ?? {};
    final isObserving = roles[adminId] == TeleconsultationRole.observer.name;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.video_call,
                    color: _getStatusColor(status),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr $doctorName',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Patient: $patientName',
                        style: GoogleFonts.poppins(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            if (specialty.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  specialty,
                  style: GoogleFonts.poppins(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            Row(
              children: [
                _PresenceBadge(
                  label: 'Patient',
                  isPresent: patientJoined,
                  isHost: false,
                ),
                const SizedBox(width: 12),
                _PresenceBadge(
                  label: 'Médecin',
                  isPresent: doctorJoined,
                  isHost: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isObserving ? Colors.orange : const Color(0xFF0066CC),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: Icon(
                  isObserving ? Icons.visibility_off : Icons.visibility,
                  color: Colors.white,
                ),
                label: Text(
                  isObserving
                      ? 'Arrêter l\'observation'
                      : 'Observer cette consultation',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () => _toggleObservation(context, isObserving),
              ),
            ),
            if (isObserving && status == TeleconsultationStatus.ongoing) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cliquez sur "Rejoindre" pour accéder à la salle d\'attente en mode observateur.',
                        style: GoogleFonts.poppins(
                          color: Colors.orange.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0066CC),
                    side: const BorderSide(color: Color(0xFF0066CC)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.video_call),
                  label: Text(
                    'Rejoindre en tant qu\'observateur',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => _joinAsObserver(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _toggleObservation(BuildContext context, bool isObserving) async {
    try {
      if (isObserving) {
        await TeleconsultationService.removeObserver(id, adminId);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vous n\'observez plus cette consultation'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        await TeleconsultationService.addObserver(id, adminId);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vous observez maintenant cette consultation'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _joinAsObserver(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ObserverWaitingRoom(
          teleconsultationId: id,
          adminId: adminId,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'scheduled':
        return Colors.blue;
      case 'waiting':
        return Colors.orange;
      case 'ongoing':
        return Colors.green;
      case 'interrupted':
        return Colors.orange.shade700;
      default:
        return Colors.grey;
    }
  }
}

class _ObserverWaitingRoom extends StatelessWidget {
  final String teleconsultationId;
  final String adminId;

  const _ObserverWaitingRoom({
    required this.teleconsultationId,
    required this.adminId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1628),
        title: Text(
          'Observation',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.orange.withOpacity(0.2),
                border: Border.all(color: Colors.orange, width: 2),
              ),
              child:
                  const Icon(Icons.visibility, color: Colors.orange, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              'Mode observateur',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Vous observez cette consultation en tant qu\'administrateur. '
                'Votre présence n\'est pas visible aux participants.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white54, fontSize: 14),
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              icon: const Icon(Icons.video_call, color: Colors.white),
              label: Text(
                'Rejoindre la consultation',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => _joinCall(context),
            ),
          ],
        ),
      ),
    );
  }

  void _joinCall(BuildContext context) async {
    final snap = await FirebaseFirestore.instance
        .collection('teleconsultations')
        .doc(teleconsultationId)
        .get();

    final data = snap.data();
    if (data == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ObserverCallPage(
          teleconsultationId: teleconsultationId,
          channelName: data['channelName'] as String? ?? teleconsultationId,
          adminId: adminId,
          patientName: data['patientName'] as String? ?? '',
          doctorName: data['doctorName'] as String? ?? '',
        ),
      ),
    );
  }
}

class _ObserverCallPage extends StatefulWidget {
  final String teleconsultationId;
  final String channelName;
  final String adminId;
  final String patientName;
  final String doctorName;

  const _ObserverCallPage({
    required this.teleconsultationId,
    required this.channelName,
    required this.adminId,
    required this.patientName,
    required this.doctorName,
  });

  @override
  State<_ObserverCallPage> createState() => _ObserverCallPageState();
}

class _ObserverCallPageState extends State<_ObserverCallPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1628),
        title: Row(
          children: [
            const Icon(Icons.visibility, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              'Observateur',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.orange.withOpacity(0.2),
                border: Border.all(color: Colors.orange, width: 2),
              ),
              child:
                  const Icon(Icons.visibility, color: Colors.orange, size: 50),
            ),
            const SizedBox(height: 24),
            Text(
              'Mode observation',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Dr ${widget.doctorName} avec ${widget.patientName}',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white54, fontSize: 14),
              ),
            ),
            const SizedBox(height: 40),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange),
                  const SizedBox(width: 12),
                  Text(
                    'En mode observateur, vous ne pouvez\npas interagir avec les participants.',
                    style: GoogleFonts.poppins(
                      color: Colors.orange.shade700,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white54),
              icon: const Icon(Icons.exit_to_app),
              label:
                  Text('Quitter l\'observation', style: GoogleFonts.poppins()),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresenceBadge extends StatelessWidget {
  final String label;
  final bool isPresent;
  final bool isHost;

  const _PresenceBadge({
    required this.label,
    required this.isPresent,
    required this.isHost,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: isPresent
              ? Colors.green.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isPresent
                ? Colors.green.withOpacity(0.3)
                : Colors.grey.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isHost ? Icons.medical_services : Icons.person,
              size: 16,
              color: isPresent ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      color: isPresent ? Colors.green : Colors.grey,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    isPresent ? 'Connecté' : 'Absent',
                    style: GoogleFonts.poppins(
                      color: isPresent ? Colors.green.shade700 : Colors.grey,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPresent ? Colors.green : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case 'scheduled':
        color = Colors.blue;
        label = 'Planifié';
        break;
      case 'waiting':
        color = Colors.orange;
        label = 'En attente';
        break;
      case 'ongoing':
        color = Colors.green;
        label = 'En cours';
        break;
      case 'interrupted':
        color = Colors.orange.shade700;
        label = 'Interrompu';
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == 'ongoing')
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
              ),
            ),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
            'Aucune téléconsultation active',
            style: GoogleFonts.poppins(
              color: Colors.black38,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Les consultations en cours apparaîtront ici',
            style: GoogleFonts.poppins(
              color: Colors.black26,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
