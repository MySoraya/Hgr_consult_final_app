import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/teleconsultation/teleconsultation_call_page.dart';
import 'package:hgr_consult/teleconsultation_service.dart';

class WaitingRoomPage extends StatefulWidget {
  final String teleconsultationId;
  final String currentUserId;
  final bool isDoctor;
  const WaitingRoomPage({
    super.key,
    required this.teleconsultationId,
    required this.currentUserId,
    required this.isDoctor,
  });

  @override
  State<WaitingRoomPage> createState() => _WaitingRoomPageState();
}

class _WaitingRoomPageState extends State<WaitingRoomPage>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  StreamSubscription? _statusSub;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.95, end: 1.05).animate(_pulseController);

    _joinSession();

    _statusSub =
        TeleconsultationService.watchTeleconsultation(widget.teleconsultationId)
            .listen(_onStatusChanged);
  }

  Future<void> _joinSession() async {
    try {
      if (widget.isDoctor) {
        await TeleconsultationService.doctorJoins(widget.teleconsultationId);
      } else {
        await TeleconsultationService.patientJoins(widget.teleconsultationId);
      }
    } catch (_) {}
  }

  void _onStatusChanged(DocumentSnapshot<Map<String, dynamic>> snap) {
    if (!snap.exists || _navigating) return;
    final data = snap.data()!;
    final status = data['status'] as String? ?? '';

    if (status == TeleconsultationStatus.ongoing && mounted) {
      _navigating = true;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TeleconsultationCallPage(
            teleconsultationId: widget.teleconsultationId,
            channelName: data['channelName'] as String? ?? '',
            currentUserId: widget.currentUserId,
            isDoctor: widget.isDoctor,
            patientName: data['patientName'] as String? ?? '',
            doctorName: data['doctorName'] as String? ?? '',
          ),
        ),
      );
    }

    if (status == TeleconsultationStatus.cancelled && mounted) {
      _showCancelledDialog();
    }
  }

  void _showCancelledDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Consultation annulée'),
        content: const Text(
            'La téléconsultation a été annulée. Veuillez contacter votre médecin.'),
        actions: [
          TextButton(
            onPressed: () {
              if (!mounted) return;
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  Future<void> _leaveWaitingRoom() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Quitter ?'),
        content:
            const Text('Voulez-vous vraiment quitter la salle d\'attente ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Oui', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _statusSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: TeleconsultationService.watchTeleconsultation(
              widget.teleconsultationId),
          builder: (context, snapshot) {
            final data = snapshot.data?.data();
            final patientName = data?['patientName'] as String? ?? '…';
            final doctorName = data?['doctorName'] as String? ?? '…';
            final status = data?['status'] as String? ?? 'scheduled';
            final patientJoined = data?['patientJoinedAt'] != null;
            final doctorJoined = data?['doctorJoinedAt'] != null;

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _leaveWaitingRoom,
                        icon: const Icon(Icons.arrow_back_ios,
                            color: Colors.white70),
                      ),
                      Text(
                        'Salle d\'attente',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 60),
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) => Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0066CC).withOpacity(0.2),
                          border: Border.all(
                              color: const Color(0xFF0066CC), width: 2),
                        ),
                        child: const Icon(Icons.video_call,
                            color: Color(0xFF0066CC), size: 60),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    widget.isDoctor
                        ? 'En attente du patient…'
                        : 'En attente du médecin…',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isDoctor
                        ? 'Patient : $patientName'
                        : 'Médecin : Dr $doctorName',
                    style: GoogleFonts.poppins(
                        color: Colors.white54, fontSize: 16),
                  ),
                  const SizedBox(height: 48),
                  _PresenceIndicator(
                    label: patientName,
                    icon: Icons.person,
                    isPresent: patientJoined,
                    role: 'Patient',
                  ),
                  const SizedBox(height: 16),
                  _PresenceIndicator(
                    label: 'Dr $doctorName',
                    icon: Icons.medical_services,
                    isPresent: doctorJoined,
                    role: 'Médecin',
                  ),
                  const Spacer(),
                  if (status == TeleconsultationStatus.waiting) _LoadingDots(),
                  const SizedBox(height: 32),
                  TextButton.icon(
                    onPressed: _leaveWaitingRoom,
                    icon: const Icon(Icons.exit_to_app, color: Colors.red),
                    label: Text(
                      'Quitter la salle d\'attente',
                      style: GoogleFonts.poppins(color: Colors.red),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PresenceIndicator extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPresent;
  final String role;

  const _PresenceIndicator({
    required this.label,
    required this.icon,
    required this.isPresent,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2940),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isPresent ? Colors.greenAccent.withOpacity(0.5) : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Icon(icon,
              color: isPresent ? Colors.greenAccent : Colors.white38, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              Text(role,
                  style:
                      GoogleFonts.poppins(color: Colors.white54, fontSize: 12)),
            ],
          ),
          const Spacer(),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isPresent ? Colors.greenAccent : Colors.grey,
              boxShadow: isPresent
                  ? [
                      BoxShadow(
                          color: Colors.greenAccent.withOpacity(0.6),
                          blurRadius: 8)
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            isPresent ? 'Connecté' : 'En attente',
            style: GoogleFonts.poppins(
              color: isPresent ? Colors.greenAccent : Colors.white38,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingDots extends StatefulWidget {
  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final value = (_ctrl.value - delay).clamp(0.0, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(
                  Colors.white24,
                  const Color(0xFF0066CC),
                  value,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
