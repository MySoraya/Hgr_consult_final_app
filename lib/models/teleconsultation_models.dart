import 'package:cloud_firestore/cloud_firestore.dart';

enum TeleconsultationType {
  patientDoctor,
  doctorDoctor,
  multiDoctor,
}

enum TeleconsultationStatus {
  scheduled,
  confirmed,
  waiting,
  ongoing,
  completed,
  cancelled,
  rescheduled,
  noShowPatient,
  noShowDoctor,
  interrupted,
}

enum ParticipantRole {
  host,
  participant,
  observer,
}

class TeleconsultationParticipant {
  final String userId;
  final ParticipantRole role;
  final String name;
  final bool isOnline;
  final DateTime? joinedAt;

  TeleconsultationParticipant({
    required this.userId,
    required this.role,
    required this.name,
    this.isOnline = false,
    this.joinedAt,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'role': role.toString().split('.').last,
    'name': name,
    'isOnline': isOnline,
    'joinedAt': joinedAt?.toIso8601String(),
  };

  factory TeleconsultationParticipant.fromJson(Map<String, dynamic> json) {
    return TeleconsultationParticipant(
      userId: json['userId'],
      role: ParticipantRole.values.firstWhere(
            (e) => e.toString() == 'ParticipantRole.${json['role']}',
      ),
      name: json['name'],
      isOnline: json['isOnline'] ?? false,
      joinedAt: json['joinedAt'] != null
          ? DateTime.parse(json['joinedAt'])
          : null,
    );
  }
}

class Teleconsultation {
  final String id;
  final TeleconsultationType type;
  final List<TeleconsultationParticipant> participants;
  final String? patientId;
  final String doctorId;
  final String? appointmentId;
  final TeleconsultationStatus status;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final String? callId;
  final String? notes;
  final String? prescriptionUrl;
  final String? roomId;
  final int reconnectAttempts;
  final List<Map<String, dynamic>> eventLogs;

  Teleconsultation({
    required this.id,
    required this.type,
    required this.participants,
    this.patientId,
    required this.doctorId,
    this.appointmentId,
    required this.status,
    required this.scheduledAt,
    this.startedAt,
    this.endedAt,
    this.callId,
    this.notes,
    this.prescriptionUrl,
    this.roomId,
    this.reconnectAttempts = 0,
    this.eventLogs = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.toString().split('.').last,
    'participants': participants.map((p) => p.toJson()).toList(),
    'patientId': patientId,
    'doctorId': doctorId,
    'appointmentId': appointmentId,
    'status': status.toString().split('.').last,
    'scheduledAt': scheduledAt.toIso8601String(),
    'startedAt': startedAt?.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'callId': callId,
    'notes': notes,
    'prescriptionUrl': prescriptionUrl,
    'roomId': roomId,
    'reconnectAttempts': reconnectAttempts,
    'eventLogs': eventLogs,
  };

  factory Teleconsultation.fromJson(String id, Map<String, dynamic> json) {
    return Teleconsultation(
      id: id,
      type: TeleconsultationType.values.firstWhere(
            (e) => e.toString() == 'TeleconsultationType.${json['type']}',
      ),
      participants: (json['participants'] as List)
          .map((p) => TeleconsultationParticipant.fromJson(p))
          .toList(),
      patientId: json['patientId'],
      doctorId: json['doctorId'],
      appointmentId: json['appointmentId'],
      status: TeleconsultationStatus.values.firstWhere(
            (e) => e.toString() == 'TeleconsultationStatus.${json['status']}',
      ),
      scheduledAt: DateTime.parse(json['scheduledAt']),
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'])
          : null,
      endedAt: json['endedAt'] != null
          ? DateTime.parse(json['endedAt'])
          : null,
      callId: json['callId'],
      notes: json['notes'],
      prescriptionUrl: json['prescriptionUrl'],
      roomId: json['roomId'],
      reconnectAttempts: json['reconnectAttempts'] ?? 0,
      eventLogs: List<Map<String, dynamic>>.from(json['eventLogs'] ?? []),
    );
  }
}