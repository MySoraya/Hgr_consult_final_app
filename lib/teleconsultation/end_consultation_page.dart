import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/teleconsultation_service.dart';

/// Page de clôture de consultation.
/// Le médecin saisit ses notes et l'URL de l'ordonnance.
/// À la validation, [TeleconsultationService.completeConsultation] est appelé,
/// ce qui crée le medical_record et envoie la notification au patient.
class EndConsultationPage extends StatefulWidget {
  final String teleconsultationId;
  final String patientName;

  const EndConsultationPage({
    super.key,
    required this.teleconsultationId,
    required this.patientName,
  });

  @override
  State<EndConsultationPage> createState() => _EndConsultationPageState();
}

class _EndConsultationPageState extends State<EndConsultationPage> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _prescriptionController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _notesController.dispose();
    _prescriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      await TeleconsultationService.completeConsultation(
        teleconsultationId: widget.teleconsultationId,
        notes: _notesController.text.trim(),
        prescriptionUrl: _prescriptionController.text.trim().isNotEmpty
            ? _prescriptionController.text.trim()
            : null,
      );

      if (!mounted) return;
      _showSuccess();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF0066CC),
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),
            Text('Consultation terminée',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Notes enregistrées. Le patient ${widget.patientName} a été notifié '
          'et son dossier médical a été mis à jour.',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54),
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066CC),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                // Retour au dashboard médecin (pop jusqu'à la racine)
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: Text('Retour au tableau de bord',
                  style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Clôture de consultation',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Carte patient
              _PatientCard(patientName: widget.patientName),
              const SizedBox(height: 28),

              // Notes cliniques
              _SectionLabel(
                icon: Icons.edit_note,
                label: 'Notes cliniques',
                required: true,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 8,
                decoration: _inputDecoration(
                  hint: 'Diagnostic, observations, recommandations, suivi…',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Veuillez saisir vos notes cliniques';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // URL Ordonnance
              _SectionLabel(
                icon: Icons.description_outlined,
                label: 'Ordonnance (URL optionnelle)',
                required: false,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _prescriptionController,
                keyboardType: TextInputType.url,
                decoration: _inputDecoration(
                  hint: 'https://storage.firebase.com/…/ordonnance.pdf',
                  prefixIcon: Icons.link,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Vous pouvez uploader l\'ordonnance dans Firebase Storage '
                'et coller l\'URL ici.',
                style: GoogleFonts.poppins(color: Colors.black38, fontSize: 12),
              ),
              const SizedBox(height: 40),

              // Bouton valider
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066CC),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                  ),
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Valider et terminer la consultation',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.black26, fontSize: 13),
      prefixIcon:
          prefixIcon != null ? Icon(prefixIcon, color: Colors.black38) : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF0066CC), width: 1.5),
      ),
    );
  }
}

class _PatientCard extends StatelessWidget {
  final String patientName;
  const _PatientCard({required this.patientName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0066CC).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF0066CC).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF0066CC),
            radius: 26,
            child: Text(
              patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20),
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patientName,
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600, fontSize: 16),
              ),
              Text(
                'Consultation terminée',
                style: GoogleFonts.poppins(color: Colors.black38, fontSize: 13),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Text(
              'Terminé',
              style: GoogleFonts.poppins(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool required;

  const _SectionLabel({
    required this.icon,
    required this.label,
    required this.required,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF0066CC), size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87),
        ),
        if (required) ...[
          const SizedBox(width: 4),
          const Text('*', style: TextStyle(color: Colors.red, fontSize: 16)),
        ],
      ],
    );
  }
}
