import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';
import 'package:hgr_consult/teleconsultation_service.dart';

class AppointmentPage extends StatefulWidget {
  const AppointmentPage({super.key});

  @override
  _AppointmentPageState createState() => _AppointmentPageState();
}

class _AppointmentPageState extends State<AppointmentPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  String? selectedSpecialty;
  String? selectedDoctorId;
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  final TextEditingController commentsController = TextEditingController();
  final TextEditingController doctorSearchController = TextEditingController();
  final FocusNode doctorSearchFocusNode = FocusNode();
  bool isLoading = false;
  bool isLoadingDoctors = false;
  bool noSpecificDoctor = false;
  List<String> specialties = [];
  List<QueryDocumentSnapshot> doctorsList = [];
  List<QueryDocumentSnapshot> filteredDoctors = [];
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  String _appointmentType = 'presentiel'; // 'presentiel' ou 'teleconsultation'

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _slideAnimation = Tween<double>(begin: 50, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();
    _fetchSpecialties();
  }

  @override
  void dispose() {
    _controller.dispose();
    doctorSearchController.dispose();
    doctorSearchFocusNode.dispose();
    commentsController.dispose();
    phoneController.dispose();
    emailController.dispose();
    nameController.dispose();
    super.dispose();
  }

  Future<void> _fetchSpecialties() async {
    try {
      final specialtyQuery =
          await FirebaseFirestore.instance.collection('specialties').get();

      final List<String> specialtyList = specialtyQuery.docs
          .map((doc) => doc['name'] as String)
          .toSet()
          .toList();

      setState(() {
        specialties = specialtyList;
      });
    } catch (e) {
      _showSnackBar(
          'Erreur lors de la récupération des spécialités', Colors.red);
    }
  }

  Future<void> _loadDoctors(String specialty) async {
    setState(() => isLoadingDoctors = true);
    try {
      final doctorQuery = await FirebaseFirestore.instance
          .collection('doctors')
          .where('specialty', isEqualTo: specialty)
          .get();

      setState(() {
        doctorsList = doctorQuery.docs;
        filteredDoctors = doctorQuery.docs;
        isLoadingDoctors = false;
      });
    } catch (e) {
      setState(() => isLoadingDoctors = false);
      _showSnackBar('Erreur de chargement des médecins', Colors.red);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0066CC),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDate) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0066CC),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedTime) {
      setState(() => selectedTime = picked);
    }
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
      ),
    );
  }

  DateTime _combineDateTime() {
    return DateTime(
      selectedDate!.year,
      selectedDate!.month,
      selectedDate!.day,
      selectedTime!.hour,
      selectedTime!.minute,
    );
  }

  Future<void> _submitAppointment() async {
    if (selectedSpecialty == null ||
        selectedDate == null ||
        selectedTime == null ||
        (!noSpecificDoctor && selectedDoctorId == null)) {
      _showSnackBar(
          'Veuillez remplir tous les champs obligatoires', Colors.orange);
      return;
    }

    setState(() => isLoading = true);

    try {
      final appointmentDate = _combineDateTime();
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userName = userDoc.data()?['name'] ?? '';

          String? doctorName;
          String? doctorIdentifier;

          if (!noSpecificDoctor && selectedDoctorId != null) {
            final doctor = doctorsList.firstWhere(
              (doc) => doc.id == selectedDoctorId,
              orElse: () => throw 'Médecin non trouvé',
            );
            doctorName = doctor['name'];
            doctorIdentifier = doctor['name'];
          } else {
            doctorName = 'À attribuer';
            doctorIdentifier = null;
          }

          final appointmentRef =
              await FirebaseFirestore.instance.collection('appointments').add({
            // Convention existante dans l'app: patientId/doctorId = champ name.
            'patientId': userName,
            'patientName': nameController.text,
            'patientPhone': phoneController.text,
            'patientEmail': userDoc.data()?['email'] ?? '',
            'doctorId': doctorIdentifier,
            'doctorName': doctorName,
            'specialty': selectedSpecialty,
            'date': appointmentDate,
            'comments': commentsController.text,
            'status': 'pending',
            'type': _appointmentType,
            'createdAt': FieldValue.serverTimestamp(),
            'noPreference': noSpecificDoctor,
          });

          // Si téléconsultation → créer le document teleconsultation
          if (_appointmentType == 'teleconsultation') {
            final patientUid = user.uid;
            final String? resolvedDoctorId =
                (!noSpecificDoctor && selectedDoctorId != null)
                    ? selectedDoctorId
                    : null;

            await TeleconsultationService.createTeleconsultation(
              appointmentId: appointmentRef.id,
              patientId: patientUid,
              patientName: nameController.text,
              doctorId: resolvedDoctorId ?? 'non-attribue',
              doctorName: doctorName ?? 'À attribuer',
              scheduledAt: appointmentDate,
              specialty: selectedSpecialty,
            );
          }

          _showSnackBar('Rendez-vous enregistré avec succès!', Colors.green);
          _resetForm();
        } else {
          _showSnackBar('Profil utilisateur non trouvé', Colors.red);
        }
      } else {
        _showSnackBar('Aucun utilisateur connecté', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Erreur: ${e.toString()}', Colors.red);
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _resetForm() {
    setState(() {
      selectedSpecialty = null;
      selectedDoctorId = null;
      selectedDate = null;
      selectedTime = null;
      noSpecificDoctor = false;
      commentsController.clear();
      phoneController.clear();
      emailController.clear();
      nameController.clear();
      doctorSearchController.clear();
      doctorsList = [];
      filteredDoctors = [];
      _appointmentType = 'presentiel';
    });
  }

  Widget _buildSectionHeader(String title, int step) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFF0066CC),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step.toString(),
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0066CC),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialtyDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        value: selectedSpecialty,
        items: specialties.map((specialty) {
          return DropdownMenuItem(
            value: specialty,
            child: Text(
              specialty,
              style: GoogleFonts.poppins(),
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            selectedSpecialty = value;
            selectedDoctorId = null;
            noSpecificDoctor = false;
            isLoadingDoctors = true;
          });
          if (value != null) _loadDoctors(value);
        },
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 15),
          prefixIcon:
              const Icon(Icons.medical_services, color: Color(0xFF0066CC)),
          hintText: 'Sélectionnez une spécialité',
          hintStyle: GoogleFonts.poppins(color: Colors.grey),
        ),
        dropdownColor: Colors.white,
        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF0066CC)),
      ),
    );
  }

  Widget _buildDoctorSearch() {
    if (isLoadingDoctors) {
      return _buildDoctorShimmer();
    }

    if (doctorsList.isEmpty) {
      return Column(
        children: [
          SvgPicture.asset(
            'assets/no_doctors.svg',
            height: 100,
          ),
          const SizedBox(height: 10),
          Text(
            'Aucun médecin disponible pour cette spécialité',
            style: GoogleFonts.poppins(color: Colors.grey),
          ),
        ],
      );
    }

    return Column(
      children: [
        TextField(
          controller: doctorSearchController,
          focusNode: doctorSearchFocusNode,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            hintText: 'Rechercher un médecin...',
            prefixIcon: const Icon(Icons.search, color: Color(0xFF0066CC)),
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
          ),
          onChanged: (value) {
            setState(() {
              filteredDoctors = doctorsList.where((doctor) {
                final name = doctor['name']?.toString().toLowerCase() ?? '';
                return name.contains(value.toLowerCase());
              }).toList();
            });
          },
        ),
        const SizedBox(height: 10),
        if (filteredDoctors.isNotEmpty)
          Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.25,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredDoctors.length,
              itemBuilder: (context, index) {
                final doctor = filteredDoctors[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF0066CC).withOpacity(0.1),
                    child: const Icon(Icons.person, color: Color(0xFF0066CC)),
                  ),
                  title: Text(
                    doctor['name'] ?? 'Nom inconnu',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    doctor['specialty'] ?? '',
                    style: GoogleFonts.poppins(
                      color: Colors.grey,
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      selectedDoctorId = doctor.id;
                      doctorSearchController.text = doctor['name'] ?? '';
                    });
                    doctorSearchFocusNode.unfocus();
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildDoctorShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            height: 70,
            width: double.infinity,
          ),
        ),
      ),
    );
  }

  Widget _buildDateTimeSelection() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0066CC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 15),
              elevation: 3,
            ),
            onPressed: () => _selectDate(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_today, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    selectedDate == null
                        ? 'Choisir une date'
                        : DateFormat('dd/MM/yyyy').format(selectedDate!),
                    style: GoogleFonts.poppins(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0066CC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 15),
              elevation: 3,
            ),
            onPressed: () => _selectTime(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.access_time, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    selectedTime == null
                        ? 'Choisir une heure'
                        : selectedTime!.format(context),
                    style: GoogleFonts.poppins(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de consultation',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _appointmentType = 'presentiel'),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: _appointmentType == 'presentiel'
                        ? const Color(0xFF0066CC)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _appointmentType == 'presentiel'
                          ? const Color(0xFF0066CC)
                          : Colors.black12,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.local_hospital_outlined,
                        color: _appointmentType == 'presentiel'
                            ? Colors.white
                            : Colors.black45,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Présentiel',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: _appointmentType == 'presentiel'
                              ? Colors.white
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () =>
                    setState(() => _appointmentType = 'teleconsultation'),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: _appointmentType == 'teleconsultation'
                        ? const Color(0xFF0066CC)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _appointmentType == 'teleconsultation'
                          ? const Color(0xFF0066CC)
                          : Colors.black12,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.video_call_outlined,
                        color: _appointmentType == 'teleconsultation'
                            ? Colors.white
                            : Colors.black45,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Téléconsultation',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: _appointmentType == 'teleconsultation'
                              ? Colors.white
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPatientForm() {
    return Column(
      children: [
        TextFormField(
          controller: nameController,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            labelText: 'Nom complet',
            labelStyle: GoogleFonts.poppins(color: Colors.grey),
            prefixIcon: const Icon(Icons.person, color: Color(0xFF0066CC)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          style: GoogleFonts.poppins(),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: phoneController,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            labelText: 'Téléphone',
            labelStyle: GoogleFonts.poppins(color: Colors.grey),
            prefixIcon: const Icon(Icons.phone, color: Color(0xFF0066CC)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          keyboardType: TextInputType.phone,
          style: GoogleFonts.poppins(),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: emailController,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            labelText: 'Email',
            labelStyle: GoogleFonts.poppins(color: Colors.grey),
            prefixIcon: const Icon(Icons.email, color: Color(0xFF0066CC)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.poppins(),
        ),
      ],
    );
  }

  Widget _buildCommentsField() {
    return TextFormField(
      controller: commentsController,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        labelText: 'Informations supplémentaires',
        labelStyle: GoogleFonts.poppins(color: Colors.grey),
        prefixIcon: const Icon(Icons.comment, color: Color(0xFF0066CC)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      maxLines: 3,
      style: GoogleFonts.poppins(),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0066CC),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 18),
          elevation: 5,
        ),
        onPressed: isLoading ? null : _submitAppointment,
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Confirmer le rendez-vous',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        title: Text(
          'Prise de Rendez-vous',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFF0066CC),
        elevation: 0,
        centerTitle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(30),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionHeader('Spécialité', 1),
                            _buildSpecialtyDropdown(),
                            if (selectedSpecialty != null) ...[
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Checkbox(
                                    value: noSpecificDoctor,
                                    onChanged: (value) {
                                      setState(() {
                                        noSpecificDoctor = value ?? false;
                                        if (noSpecificDoctor) {
                                          selectedDoctorId = null;
                                          doctorSearchController.clear();
                                        }
                                      });
                                    },
                                    activeColor: const Color(0xFF0066CC),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  Text(
                                    "Je n'ai pas de médecin préféré",
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF0066CC),
                                    ),
                                  ),
                                ],
                              ),
                              if (!noSpecificDoctor) ...[
                                _buildSectionHeader('Médecin', 2),
                                _buildDoctorSearch(),
                              ],
                              _buildSectionHeader('Date et Heure', 3),
                              _buildDateTimeSelection(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (selectedSpecialty != null) ...[
                      const SizedBox(height: 20),
                      Card(
                        elevation: 5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader('Type de consultation', 4),
                              const SizedBox(height: 10),
                              _buildAppointmentTypeSelector(),
                              const SizedBox(height: 20),
                              _buildSectionHeader('Informations Patient', 5),
                              _buildPatientForm(),
                              const SizedBox(height: 20),
                              _buildSectionHeader('Commentaires', 6),
                              _buildCommentsField(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildSubmitButton(),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
