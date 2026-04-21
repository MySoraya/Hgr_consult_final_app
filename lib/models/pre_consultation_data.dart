class PreConsultationData {
  final List<String> symptoms;
  final Map<String, dynamic> vitalSigns;
  final String? allergies;
  final String? currentMedications;
  final String? reasonForConsultation;
  final int? painLevel;
  final List<String> chronicConditions;
  final DateTime submittedAt;

  PreConsultationData({
    required this.symptoms,
    required this.vitalSigns,
    this.allergies,
    this.currentMedications,
    this.reasonForConsultation,
    this.painLevel,
    required this.chronicConditions,
    required this.submittedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'symptoms': symptoms,
      'vitalSigns': vitalSigns,
      'allergies': allergies,
      'currentMedications': currentMedications,
      'reasonForConsultation': reasonForConsultation,
      'painLevel': painLevel,
      'chronicConditions': chronicConditions,
      'submittedAt': submittedAt.toIso8601String(),
    };
  }

  factory PreConsultationData.fromMap(Map<String, dynamic> map) {
    return PreConsultationData(
      symptoms: List<String>.from(map['symptoms'] ?? []),
      vitalSigns: map['vitalSigns'] ?? {},
      allergies: map['allergies'],
      currentMedications: map['currentMedications'],
      reasonForConsultation: map['reasonForConsultation'],
      painLevel: map['painLevel'],
      chronicConditions: List<String>.from(map['chronicConditions'] ?? []),
      submittedAt: DateTime.parse(map['submittedAt']),
    );
  }
}