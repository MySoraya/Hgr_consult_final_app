import 'package:cloud_firestore/cloud_firestore.dart';

class TeleconsultationStatus {
  static const scheduled = 'scheduled';
  static const waiting = 'waiting';
  static const ongoing = 'ongoing';
  static const interrupted = 'interrupted';
  static const completed = 'completed';
  static const cancelled = 'cancelled';
}

class TeleconsultationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<String> createTeleconsultation({
    required String appointmentId,
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required DateTime scheduledAt,
    String? specialty,
  }) async {
    final ref = _db.collection('teleconsultations').doc();
    await ref.set({
      'appointmentId': appointmentId,
      'channelName': 'hgr_$appointmentId',
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'participants': [patientId, doctorId],
      'roles': {
        patientId: 'participant',
        doctorId: 'host',
      },
      'status': TeleconsultationStatus.scheduled,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'createdAt': FieldValue.serverTimestamp(),
      'patientJoinedAt': null,
      'doctorJoinedAt': null,
      'endedAt': null,
      'notes': null,
      'prescriptionUrl': null,
      'medicalRecordId': null,
      'specialty': specialty,
    });
    return ref.id;
  }

  static Future<void> patientJoins(String id) async {
    await _db.collection('teleconsultations').doc(id).update({
      'status': TeleconsultationStatus.waiting,
      'patientJoinedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> doctorJoins(String id) async {
    await _db.collection('teleconsultations').doc(id).update({
      'status': TeleconsultationStatus.ongoing,
      'doctorJoinedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> markInterrupted(String id) async {
    await _db.collection('teleconsultations').doc(id).update({
      'status': TeleconsultationStatus.interrupted,
    });
  }

  static Future<void> markResumed(String id) async {
    await _db.collection('teleconsultations').doc(id).update({
      'status': TeleconsultationStatus.ongoing,
    });
  }

  static Future<void> completeConsultation({
    required String teleconsultationId,
    required String notes,
    String? prescriptionUrl,
  }) async {
    final teleRef = _db.collection('teleconsultations').doc(teleconsultationId);
    final teleSnap = await teleRef.get();
    if (!teleSnap.exists) {
      throw Exception('Téléconsultation introuvable');
    }
    final data = teleSnap.data()!;
    final medicalRef = _db.collection('medical_records').doc();

    await teleRef.update({
      'status': TeleconsultationStatus.completed,
      'notes': notes,
      'prescriptionUrl': prescriptionUrl,
      'endedAt': FieldValue.serverTimestamp(),
    });

    await medicalRef.set({
      'patientId': data['patientId'],
      'patientName': data['patientName'],
      'doctorId': data['doctorId'],
      'doctorName': data['doctorName'],
      'appointmentId': data['appointmentId'],
      'teleconsultationId': teleconsultationId,
      'specialty': data['specialty'],
      'notes': notes,
      'prescriptionUrl': prescriptionUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'type': 'teleconsultation',
    });

    await _db.collection('notifications').add({
      'userId': data['patientId'],
      'title': 'Consultation terminée',
      'body': 'Votre téléconsultation est terminée. Vos notes sont disponibles.',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await teleRef.update({'medicalRecordId': medicalRef.id});
  }

  static Future<void> cancelTeleconsultation(String id) async {
    await _db.collection('teleconsultations').doc(id).update({
      'status': TeleconsultationStatus.cancelled,
    });
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchTeleconsultation(
    String id,
  ) {
    return _db.collection('teleconsultations').doc(id).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> patientTeleconsultations(
    String patientId,
  ) {
    return _db
        .collection('teleconsultations')
        .where('patientId', isEqualTo: patientId)
        .orderBy('scheduledAt', descending: true)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> doctorTeleconsultations(
    String doctorId,
  ) {
    return _db
        .collection('teleconsultations')
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('scheduledAt', descending: true)
        .snapshots();
  }

  static Future<void> sendFallbackMessage({
    required String teleId,
    required String senderId,
    required String text,
  }) async {
    await _db
        .collection('teleconsultations')
        .doc(teleId)
        .collection('messages')
        .add({
      'senderId': senderId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watchFallbackMessages(
    String teleId,
  ) {
    return _db
        .collection('teleconsultations')
        .doc(teleId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  // Compat: utilisé ailleurs dans l'app.
  static Future<DocumentSnapshot<Map<String, dynamic>>?> getByAppointmentId(
    String appointmentId,
  ) async {
    final query = await _db
        .collection('teleconsultations')
        .where('appointmentId', isEqualTo: appointmentId)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return query.docs.first;
  }

  // Compat: utilisé par la page admin.
  static Future<void> addObserver(String teleconsultationId, String adminId) {
    return _db.collection('teleconsultations').doc(teleconsultationId).update({
      'roles.$adminId': 'observer',
      'participants': FieldValue.arrayUnion([adminId]),
    });
  }

  static Future<void> removeObserver(
    String teleconsultationId,
    String adminId,
  ) {
    return _db.collection('teleconsultations').doc(teleconsultationId).update({
      'roles.$adminId': FieldValue.delete(),
      'participants': FieldValue.arrayRemove([adminId]),
    });
  }
}
