import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../services/teleconsultation_service.dart';
import 'package:hgr_consult/teleconsultation/doctor_consultation_management_page.dart';

class DoctorAppointmentsPage extends StatefulWidget {
  const DoctorAppointmentsPage({super.key});

  @override
  _DoctorAppointmentsPageState createState() => _DoctorAppointmentsPageState();
}

class _DoctorAppointmentsPageState extends State<DoctorAppointmentsPage> {
  List<Map<String, dynamic>> appointment = [];
  bool isLoading = true;
  int confirmedCount = 0;
  int pendingCount = 0;
  int canceledCount = 0;
  String searchQuery = '';
  String filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _fetchAppointment();
    _setupNotifications();
  }

  Future<void> _fetchAppointment() async {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      _showSnackBar('Erreur: Utilisateur non connecté', Colors.red);
      setState(() => isLoading = false);
      return;
    }

    final String doctorUid = currentUser.uid;

    try {
      final QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('appointments')
          .get();

      final List<Map<String, dynamic>> loadedAppointment = [];

      String doctorPhone = '';
      try {
        final doctorDoc = await FirebaseFirestore.instance
            .collection('doctors')
            .doc(doctorUid)
            .get();
        if (doctorDoc.exists) {
          doctorPhone = doctorDoc.data()?['telephone'] ?? '';
        }
      } catch (e) {
        print('Erreur récupération médecin: $e');
      }

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        final appointmentDoctorId = data['doctorId'] ?? '';

        if (appointmentDoctorId == doctorPhone ||
            (doctorPhone.isEmpty && appointmentDoctorId == doctorUid)) {

          loadedAppointment.add({
            'id': doc.id,
            'patientId': data['patientId'] ?? 'Inconnu',
            'patientName': data['patientName'] ?? 'Inconnu',
            'patientPhone': data['patientPhone'] ?? '',
            'patientEmail': data['patientEmail'] ?? '',
            'date': data['date'] != null
                ? (data['date'] as Timestamp).toDate()
                : DateTime.now(),
            'status': data['status'] ?? 'pending',
            'details': data['comments'] ?? 'Pas de détails',
            'comments': data['comments'] ?? '',
            'medicalNotes': data['medicalNotes'] ?? '',
            'medicalFile': data['medicalFile'] ?? '',
            'specialty': data['specialty'] ?? '',
            'type': data['type'] ?? 'presentiel', // AJOUTÉ
          });
        }
      }

      setState(() {
        appointment = loadedAppointment;
        confirmedCount = appointment
            .where((appointment) => appointment['status'] == 'confirmed')
            .length;
        pendingCount = appointment
            .where((appointment) => appointment['status'] == 'pending')
            .length;
        canceledCount = appointment
            .where((appointment) => appointment['status'] == 'canceled')
            .length;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showSnackBar(
          'Erreur lors de la récupération des rendez-vous : $e', Colors.red);
    }
  }

  bool _isTeleconsultation(Map<String, dynamic> appointment) {
    return appointment['type'] == 'teleconsultation';
  }

  Future<void> _handleTeleconsultation(Map<String, dynamic> appointment) async {
    // Récupérer la téléconsultation associée
    final teleconsultation = await TeleconsultationService.getByAppointmentId(appointment['id']);

    if (teleconsultation == null || !teleconsultation.exists) {
      _showSnackBar('Erreur: Téléconsultation non trouvée', Colors.red);
      return;
    }

    final data = teleconsultation.data()!;
    final status = data['status'] ?? 'scheduled';

    // Rediriger vers la page de gestion selon le statut
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DoctorConsultationManagementPage(
          teleconsultationId: teleconsultation.id,
          channelName: data['channelName'] ?? '',
          patientName: appointment['patientName'],
          doctorName: appointment['doctorName'] ?? 'Dr',
          scheduledAt: (data['scheduledAt'] as Timestamp).toDate(),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredAppointments() {
    return appointment.where((appointment) {
      if (filterStatus != 'all' && appointment['status'] != filterStatus) {
        return false;
      }

      if (searchQuery.isNotEmpty) {
        final patientName = appointment['patientName'].toLowerCase();
        final patientId = appointment['patientId'].toLowerCase();
        return patientName.contains(searchQuery.toLowerCase()) ||
            patientId.contains(searchQuery.toLowerCase());
      }

      return true;
    }).toList();
  }

  Future<void> _setupNotifications() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showSnackBar(
          'Notification : ${message.notification?.body}', Colors.blueAccent);
    });
  }

  Future<void> _updateAppointmentStatus(
      String appointmentId, String newStatus) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: Text('Voulez-vous vraiment ${newStatus == 'confirmed' ? 'confirmer' : newStatus == 'canceled' ? 'annuler' : 'mettre en attente'} ce rendez-vous ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .update({'status': newStatus});
      _showSnackBar('Statut mis à jour avec succès !', Colors.green);
      _fetchAppointment();
    } catch (e) {
      _showSnackBar('Erreur : $e', Colors.red);
    }
  }

  Future<void> _addMedicalNote(String appointmentId) async {
    final TextEditingController noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une note médicale'),
        content: TextField(
          controller: noteController,
          decoration: const InputDecoration(hintText: 'Note médicale'),
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              if (noteController.text.trim().isEmpty) {
                _showSnackBar('Veuillez entrer une note', Colors.orange);
                return;
              }

              try {
                await FirebaseFirestore.instance
                    .collection('appointments')
                    .doc(appointmentId)
                    .update({'medicalNotes': noteController.text.trim()});
                _showSnackBar('Note ajoutée avec succès !', Colors.green);
                Navigator.pop(context);
                _fetchAppointment();
              } catch (e) {
                _showSnackBar('Erreur : $e', Colors.red);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadFile(String appointmentId) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );

      if (result != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        File file = File(result.files.single.path!);
        final fileName = result.files.single.name;
        final timestamp = DateTime.now().millisecondsSinceEpoch;

        final ref = FirebaseStorage.instance
            .ref()
            .child('medical_files/$appointmentId/$timestamp_$fileName');

        await ref.putFile(file);
        String downloadUrl = await ref.getDownloadURL();

        await FirebaseFirestore.instance
            .collection('appointments')
            .doc(appointmentId)
            .update({
          'medicalFile': downloadUrl,
        });

        Navigator.pop(context);
        _showSnackBar('Fichier téléchargé avec succès !', Colors.green);
        _fetchAppointment();
      }
    } catch (e) {
      Navigator.pop(context);
      _showSnackBar('Erreur lors du téléchargement : $e', Colors.red);
    }
  }

  Future<void> _downloadFile(String url) async {
    if (url.isEmpty) {
      _showSnackBar('Aucun fichier disponible', Colors.orange);
      return;
    }
    _showSnackBar('Ouverture du fichier en cours...', Colors.blue);
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return Colors.green;
      case 'canceled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Icons.check_circle;
      case 'canceled':
        return Icons.cancel;
      default:
        return Icons.pending;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmé';
      case 'canceled':
        return 'Annulé';
      default:
        return 'En attente';
    }
  }

  Widget _buildStatCard(String title, int count, Color color) {
    return Expanded(
      child: Card(
        color: color,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: filterStatus == value,
      onSelected: (_) => setState(() => filterStatus = value),
      selectedColor: const Color(0xFF0066CC).withOpacity(0.2),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          SizedBox(width: 80, child: Text('$label :', style: const TextStyle(fontWeight: FontWeight.w500))),
          Expanded(child: Text(value.isNotEmpty ? value : 'Non renseigné')),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? Colors.grey[200],
        foregroundColor: color != null ? Colors.white : const Color(0xFF0066CC),
      ),
    );
  }

  void _showStatusUpdateDialog(Map<String, dynamic> appointment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mettre à jour le statut'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Statut actuel : ${_getStatusText(appointment['status'])}'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                _updateAppointmentStatus(appointment['id'], 'confirmed');
                Navigator.pop(context);
              },
              child: const Text('Confirmer'),
            ),
            ElevatedButton(
              onPressed: () {
                _updateAppointmentStatus(appointment['id'], 'pending');
                Navigator.pop(context);
              },
              child: const Text('En attente'),
            ),
            ElevatedButton(
              onPressed: () {
                _updateAppointmentStatus(appointment['id'], 'canceled');
                Navigator.pop(context);
              },
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredAppointments = _getFilteredAppointments();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Rendez-vous'),
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                isLoading = true;
              });
              _fetchAppointment();
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                _buildStatCard('Confirmés', confirmedCount, Colors.green),
                const SizedBox(width: 8),
                _buildStatCard('En attente', pendingCount, Colors.orange),
                const SizedBox(width: 8),
                _buildStatCard('Annulés', canceledCount, Colors.red),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou ID patient...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0066CC)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                _buildFilterChip('Tous', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('En attente', 'pending'),
                const SizedBox(width: 8),
                _buildFilterChip('Confirmés', 'confirmed'),
                const SizedBox(width: 8),
                _buildFilterChip('Annulés', 'canceled'),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: filteredAppointments.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    searchQuery.isNotEmpty || filterStatus != 'all'
                        ? 'Aucun résultat trouvé'
                        : 'Aucun rendez-vous pour le moment',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: filteredAppointments.length,
              itemBuilder: (context, index) {
                final appointmentData = filteredAppointments[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ExpansionTile(
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          backgroundColor: _getStatusColor(appointmentData['status']),
                          child: Icon(_getStatusIcon(appointmentData['status']),
                              color: Colors.white, size: 20),
                        ),
                        if (_isTeleconsultation(appointmentData))
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.purple,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.video_call, size: 10, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      appointmentData['patientName'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '📅 ${formatDate(appointmentData['date'])}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(appointmentData['status']),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getStatusText(appointmentData['status']),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Informations patient',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            _buildInfoRow(Icons.person, 'Nom', appointmentData['patientName']),
                            _buildInfoRow(Icons.phone, 'Téléphone', appointmentData['patientPhone']),
                            _buildInfoRow(Icons.email, 'Email', appointmentData['patientEmail']),
                            const Divider(),
                            const Text('Détails du rendez-vous',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            _buildInfoRow(Icons.video_label, 'Type',
                                _isTeleconsultation(appointmentData) ? 'Téléconsultation' : 'Présentiel'),
                            _buildInfoRow(Icons.description, 'Détails', appointmentData['details']),
                            const Divider(),
                            const Text('Notes médicales',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                appointmentData['medicalNotes'].isNotEmpty
                                    ? appointmentData['medicalNotes']
                                    : 'Aucune note médicale',
                              ),
                            ),
                            if (appointmentData['medicalFile'].isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const Text('Documents médicaux',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () => _downloadFile(appointmentData['medicalFile']),
                                icon: const Icon(Icons.download),
                                label: const Text('Télécharger le fichier'),
                              ),
                            ],
                            const Divider(),
                            const Text('Actions',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (_isTeleconsultation(appointmentData)) ...[
                                  _buildActionButton(
                                    icon: Icons.video_call,
                                    label: 'Téléconsultation',
                                    onPressed: () => _handleTeleconsultation(appointmentData),
                                    color: Colors.purple,
                                  ),
                                ],
                                _buildActionButton(
                                  icon: Icons.note_add,
                                  label: 'Ajouter note',
                                  onPressed: () => _addMedicalNote(appointmentData['id']),
                                ),
                                _buildActionButton(
                                  icon: Icons.upload_file,
                                  label: 'Téléverser fichier',
                                  onPressed: () => _uploadFile(appointmentData['id']),
                                ),
                                _buildActionButton(
                                  icon: Icons.update,
                                  label: 'Changer statut',
                                  onPressed: () => _showStatusUpdateDialog(appointmentData),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}