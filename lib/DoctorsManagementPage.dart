import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class DoctorsListPage extends StatefulWidget {
  const DoctorsListPage({super.key});

  @override
  _DoctorsListPageState createState() => _DoctorsListPageState();
}

class _DoctorsListPageState extends State<DoctorsListPage> {
  String _selectedSpecialty = "Toutes";
  List<String> _specialties = ["Toutes"];
  bool _isLoading = true;
  List<DocumentSnapshot> _doctors = [];

  @override
  void initState() {
    super.initState();
    _fetchDoctorsAndSpecialties();
  }

  Future<void> _fetchDoctorsAndSpecialties() async {
    setState(() => _isLoading = true);
    try {
      final doctorsQuery = await FirebaseFirestore.instance
          .collection('users')
          .orderBy('createdAt')
          .get();

      Set<String> specialtySet = {"Toutes"};
      for (var doc in doctorsQuery.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data.containsKey('specialty') && data['specialty'] != null) {
          specialtySet.add(data['specialty'].toString());
        }
      }

      setState(() {
        _doctors = doctorsQuery.docs;
        _specialties = specialtySet.toList()..sort();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackbar("Erreur de chargement: ${e.toString()}");
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.yellowAccent,
        behavior: SnackBarBehavior.fixed,
      ),
    );
  }

  List<DocumentSnapshot> get _filteredDoctors {
    if (_selectedSpecialty == "Toutes") return _doctors;
    return _doctors.where((doctor) {
      final data = doctor.data() as Map<String, dynamic>;
      return data.containsKey('specialty') &&
          data['specialty'] == _selectedSpecialty;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Stack(
        children: [
          _buildBackground(),
          Column(
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.blue),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              _buildHeader(),
              _buildSpecialtyFilter(),
              Expanded(child: _buildDoctorsList()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.2,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(100),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          _buildLogo(),
          const SizedBox(height: 10),
          _buildTitle(),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.blue,
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(Icons.medical_services, size: 40, color: Colors.white),
    );
  }

  Widget _buildTitle() {
    return Text(
      "Liste des Médecins",
      style: GoogleFonts.poppins(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.blue,
      ),
    );
  }

  Widget _buildSpecialtyFilter() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 8,
            spreadRadius: 3,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedSpecialty,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.filter_alt, color: Colors.blue),
        ),
        items: _specialties.map((specialty) {
          return DropdownMenuItem(
            value: specialty,
            child: Text(specialty, style: GoogleFonts.poppins()),
          );
        }).toList(),
        onChanged: (value) {
          setState(() => _selectedSpecialty = value!);
        },
      ),
    );
  }

  Widget _buildDoctorsList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.blue),
      );
    }

    if (_filteredDoctors.isEmpty) {
      return Center(
        child: Text(
          _selectedSpecialty == "Toutes"
              ? "Aucun médecin trouvé"
              : "Aucun médecin dans cette spécialité",
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 20),
        itemCount: _filteredDoctors.length,
        itemBuilder: (context, index) {
          final doctor = _filteredDoctors[index];
          return _buildDoctorCard(doctor);
        },
      ),
    );
  }

  Widget _buildDoctorCard(DocumentSnapshot doctor) {
    final data = doctor.data() as Map<String, dynamic>;
    final specialty = data.containsKey('specialty')
        ? data['specialty']?.toString() ?? 'Non spécifiée'
        : 'Non spécifiée';

    final department = data.containsKey('department')
        ? data['department']?.toString() ?? 'Non spécifié'
        : 'Non spécifié';

    Color specialtyColor = _getSpecialtyColor(specialty);

    return Card(
      margin: const EdgeInsets.only(top: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    data['name']?.toString() ?? 'Nom inconnu',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: specialtyColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: specialtyColor),
                  ),
                  child: Text(
                    specialty,
                    style: GoogleFonts.poppins(
                      color: specialtyColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildDoctorDetail(
                Icons.email, data['email']?.toString() ?? 'Email inconnu'),
            _buildDoctorDetail(Icons.phone,
                data['telephone']?.toString() ?? 'Téléphone inconnu'),
            _buildDoctorDetail(Icons.business, department),

            if (data.containsKey('maxAppointmentsPerDay') &&
                data['maxAppointmentsPerDay'] != null)
              _buildDoctorDetail(
                Icons.calendar_today,
                '${data['maxAppointmentsPerDay']} rendez-vous/jour',
              ),
            if (data.containsKey('createdAt') && data['createdAt'] != null)
              _buildDoctorDetail(
                Icons.date_range,
                'Inscrit le ${(data['createdAt'] as Timestamp).toDate().toString().substring(0, 10)}',
              ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.orange),
                  tooltip: 'Modifier',
                  onPressed: () => _modifierMedecin(context, doctor),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Supprimer',
                  onPressed: () => _supprimerMedecin(context, doctor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getSpecialtyColor(String specialty) {
    switch (specialty.toLowerCase()) {
      case 'neurologie':
        return Colors.purple;
      case 'cardiologie':
        return Colors.red;
      case 'pediatrie':
        return Colors.blue;
      default:
        return Colors.green;
    }
  }

  Widget _buildDoctorDetail(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(),
            ),
          ),
        ],
      ),
    );
  }

  void _supprimerMedecin(BuildContext context, DocumentSnapshot doc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer ce médecin ?"),
        content: const Text("Cette action est irréversible."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                print("Suppression du médecin avec ID : ${doc.id}");
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(doc.id)
                    .delete();
                Navigator.pop(context);
                await _fetchDoctorsAndSpecialties();
                _showErrorSnackbar("Médecin supprimé avec succès");
              } catch (e) {
                print("Erreur lors de la suppression : $e");
                Navigator.pop(context);
                _showErrorSnackbar("Erreur lors de la suppression : $e");
              }
            },
            child: const Text("Supprimer"),
          ),
        ],
      ),
    );
  }

  void _modifierMedecin(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final TextEditingController nameController =
    TextEditingController(text: data['name']);
    final TextEditingController specialtyController =
    TextEditingController(text: data['specialty']);
    final TextEditingController telephoneController =
    TextEditingController(text: data['telephone']);
    final TextEditingController emailController =
    TextEditingController(text: data['email']);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Modifier Médecin"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Nom"),
              ),
              TextField(
                controller: specialtyController,
                decoration: const InputDecoration(labelText: "Spécialité"),
              ),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
              ),
              TextField(
                controller: telephoneController,
                decoration: const InputDecoration(labelText: "Téléphone"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(doc.id)
                    .update({
                  'name': nameController.text.trim(),
                  'specialty': specialtyController.text.trim(),
                  'email': emailController.text.trim(),
                  'telephone': telephoneController.text.trim(),
                });
                Navigator.pop(dialogContext);
                await _fetchDoctorsAndSpecialties();
                _showErrorSnackbar("Médecin modifié avec succès");
              } catch (e) {
                Navigator.pop(dialogContext);
                _showErrorSnackbar("Erreur lors de la modification : $e");
              }
            },
            child: const Text("Enregistrer"),
          ),
        ],
      ),
    );
  }
}