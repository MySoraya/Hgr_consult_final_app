import 'package:cloud_firestore/cloud_firestore.dart';

enum TeleconsultationType {
  patientDoctor,
  doctorDoctor,
  group,
}

enum TeleconsultationStatus {
  scheduled,
  waiting,
  ongoing,
  interrupted,
  completed,
  cancelled,
}

enum TeleconsultationRole {
  host,
  participant,
  observer,
}

class Teleconsultation {
  final String id;
  final String appointmentId;
  final String channelName;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final TeleconsultationStatus status;
  final DateTime scheduledAt;
  final DateTime createdAt;
  final TeleconsultationType? type;
  final String? specialty;
  final String? notes;
  final String? prescriptionUrl;
  final String? medicalRecordId;
  final DateTime? patientJoinedAt;
  final DateTime? doctorJoinedAt;
  final DateTime? endedAt;
  final List<String> participants;
  final Map<String, TeleconsultationRole> roles;

  Teleconsultation({
    required this.id,
    required this.appointmentId,
    required this.channelName,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.status,
    required this.scheduledAt,
    required this.createdAt,
    this.type,
    this.specialty,
    this.notes,
    this.prescriptionUrl,
    this.medicalRecordId,
    this.patientJoinedAt,
    this.doctorJoinedAt,
    this.endedAt,
    required this.participants,
    required this.roles,
  });

  factory Teleconsultation.fromMap(String id, Map<String, dynamic> data) {
    return Teleconsultation(
      id: id,
      appointmentId: data['appointmentId'] ?? '',
      channelName: data['channelName'] ?? '',
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      status: _parseStatus(data['status']),
      scheduledAt: _parseDateTime(data['scheduledAt']),
      createdAt: _parseDateTime(data['createdAt']),
      type: _parseType(data['type']),
      specialty: data['specialty'],
      notes: data['notes'],
      prescriptionUrl: data['prescriptionUrl'],
      medicalRecordId: data['medicalRecordId'],
      patientJoinedAt: _parseNullableDateTime(data['patientJoinedAt']),
      doctorJoinedAt: _parseNullableDateTime(data['doctorJoinedAt']),
      endedAt: _parseNullableDateTime(data['endedAt']),
      participants: List<String>.from(data['participants'] ?? []),
      roles: _parseRoles(data['roles']),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static TeleconsultationStatus _parseStatus(dynamic value) {
    if (value is String) {
      return TeleconsultationStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TeleconsultationStatus.scheduled,
      );
    }
    return TeleconsultationStatus.scheduled;
  }

  static TeleconsultationType? _parseType(dynamic value) {
    if (value is String) {
      return TeleconsultationType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TeleconsultationType.patientDoctor,
      );
    }
    return null;
  }

  static Map<String, TeleconsultationRole> _parseRoles(dynamic value) {
    if (value == null) return {};
    final Map<String, TeleconsultationRole> result = {};
    if (value is Map) {
      value.forEach((key, val) {
        if (val is String) {
          result[key] = TeleconsultationRole.values.firstWhere(
            (e) => e.name == val,
            orElse: () => TeleconsultationRole.participant,
          );
        }
      });
    }
    return result;
  }

  Map<String, dynamic> toMap() {
    return {
      'appointmentId': appointmentId,
      'channelName': channelName,
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'status': status.name,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'createdAt': Timestamp.fromDate(createdAt),
      'type': type?.name,
      'specialty': specialty,
      'notes': notes,
      'prescriptionUrl': prescriptionUrl,
      'medicalRecordId': medicalRecordId,
      'patientJoinedAt':
          patientJoinedAt != null ? Timestamp.fromDate(patientJoinedAt!) : null,
      'doctorJoinedAt':
          doctorJoinedAt != null ? Timestamp.fromDate(doctorJoinedAt!) : null,
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'participants': participants,
      'roles': roles.map((key, value) => MapEntry(key, value.name)),
    };
  }
}
