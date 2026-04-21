import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegistrationScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final bool isEditing;

  const RegistrationScreen({super.key, this.userData, this.isEditing = false});

  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final TextEditingController confirmpassController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  String role = "Patient";
  String? selectedDepartmentId;
  String? selectedDepartmentName;
  String? selectedSpecialtyId;
  String? selectedSpecialtyName;
  bool showProgress = false;
  bool _passwordRequired = true;

  final _auth = FirebaseAuth.instance;
  final _formkey = GlobalKey<FormState>();
  bool _isObscure = true;
  bool _isObscure2 = true;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing && widget.userData != null) {
      nameController.text = widget.userData!['name'] ?? '';
      emailController.text = widget.userData!['email'] ?? '';
      phoneController.text = widget.userData!['telephone'] ?? '';
      role = widget.userData!['role'] ?? 'Patient';
      _passwordRequired = false;

      if (role == "Médecin") {
        _loadDoctorData();
      }
    }
  }

  Future<void> _loadDoctorData() async {
    try {
      final doctorQuery = await FirebaseFirestore.instance
          .collection("doctors")
          .where('email', isEqualTo: widget.userData!['email'])
          .limit(1)
          .get();

      if (doctorQuery.docs.isNotEmpty) {
        final doctorData = doctorQuery.docs.first.data();
        setState(() {
          selectedDepartmentName = doctorData['department'];
          selectedSpecialtyName = doctorData['specialty'];
        });

        await _findDepartmentAndSpecialtyIds();
      }
    } catch (e) {
      print("Erreur chargement données médecin: $e");
    }
  }

  Future<void> _findDepartmentAndSpecialtyIds() async {
    final deptQuery = await FirebaseFirestore.instance
        .collection("departments")
        .where("name", isEqualTo: selectedDepartmentName)
        .limit(1)
        .get();

    if (deptQuery.docs.isNotEmpty) {
      setState(() {
        selectedDepartmentId = deptQuery.docs.first.id;
      });
    }

    if (selectedDepartmentId != null && selectedSpecialtyName != null) {
      final specQuery = await FirebaseFirestore.instance
          .collection("specialties")
          .where("name", isEqualTo: selectedSpecialtyName)
          .where("departmentId", isEqualTo: selectedDepartmentId)
          .limit(1)
          .get();

      if (specQuery.docs.isNotEmpty) {
        setState(() {
          selectedSpecialtyId = specQuery.docs.first.id;
        });
      }
    }
  }

  void signUp(String email, String password, String role, String telephone,
      String name, String? departmentId, String? specialtyId) async {
    if (_formkey.currentState!.validate()) {
      try {
        setState(() => showProgress = true);

        if (widget.isEditing) {
          await _updateUser(
              email, role, telephone, name, departmentId, specialtyId);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("$role mis à jour avec succès!")),
          );
          Navigator.pop(context);
        } else {
          UserCredential userCredential = await _auth
              .createUserWithEmailAndPassword(email: email, password: password);

          await postDetailsToFirestore(
              email, role, telephone, name, departmentId, specialtyId);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("$role enregistré avec succès!")),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        setState(() => showProgress = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur: ${e.toString()}")),
        );
      }
    }
  }

  Future<void> _updateUser(String email, String role, String telephone,
      String name, String? departmentId, String? specialtyId) async {
    try {
      await FirebaseFirestore.instance
          .collection("users")
          .doc(widget.userData!['uid'])
          .update({
        'email': email,
        'role': role,
        'telephone': telephone,
        'name': name,
        'searchKeywords': _generateSearchKeywords(name, email, telephone),
      });

      if (role == "Médecin") {
        final doctorQuery = await FirebaseFirestore.instance
            .collection("doctors")
            .where('email', isEqualTo: widget.userData!['email'])
            .limit(1)
            .get();

        if (doctorQuery.docs.isNotEmpty) {
          await doctorQuery.docs.first.reference.update({
            'email': email,
            'name': name,
            'telephone': telephone,
            'department': selectedDepartmentName,
            'specialty': selectedSpecialtyName,
          });
        } else {
          await FirebaseFirestore.instance.collection("doctors").add({
            'email': email,
            'name': name,
            'telephone': telephone,
            'department': selectedDepartmentName,
            'specialty': selectedSpecialtyName,
            'maxAppointmentsPerDay': 2,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      } else {
        final doctorQuery = await FirebaseFirestore.instance
            .collection("doctors")
            .where('email', isEqualTo: widget.userData!['email'])
            .limit(1)
            .get();

        if (doctorQuery.docs.isNotEmpty) {
          await doctorQuery.docs.first.reference.delete();
        }
      }
    } catch (e) {
      print("❌ ERREUR mise à jour: ${e.toString()}");
      rethrow;
    }
  }

  Future<void> postDetailsToFirestore(
      String email,
      String role,
      String telephone,
      String name,
      String? departmentId,
      String? specialtyId) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
          'email': email,
          'role': role,
          'uid': user.uid,
          'telephone': telephone,
          'name': name,
          'searchKeywords': _generateSearchKeywords(name, email, telephone),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (role == "Médecin") {
        if (selectedDepartmentName == null || selectedSpecialtyName == null) {
          throw Exception("Données manquantes pour le médecin");
        }

        await FirebaseFirestore.instance.collection("doctors").add({
          'email': email,
          'name': name,
          'telephone': telephone,
          'department': selectedDepartmentName,
          'specialty': selectedSpecialtyName,
          'maxAppointmentsPerDay': 2,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print("❌ ERREUR: ${e.toString()}");
      rethrow;
    } finally {
      setState(() => showProgress = false);
    }
  }

  List<String> _generateSearchKeywords(
      String name, String email, String phone) {
    final keywords = <String>[];
    keywords.addAll(name.toLowerCase().split(' '));
    if (email.contains('@')) {
      keywords.add(email.toLowerCase().split('@')[0]);
    }
    if (phone.isNotEmpty) {
      keywords.add(phone);
    }
    return keywords.where((k) => k.isNotEmpty).toList();
  }

  Widget _buildBackground() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.3,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(100),
          ),
        ),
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
      child: Icon(
        widget.isEditing ? Icons.edit : Icons.person_add,
        size: 40,
        color: Colors.white,
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.isEditing ? "Modifier Utilisateur" : "Inscription",
      style: GoogleFonts.poppins(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.blue,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: nameController,
      decoration: InputDecoration(
        labelText: 'Nom complet',
        prefixIcon: const Icon(Icons.person, color: Colors.blue),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (value) {
        if (value!.isEmpty) return "Le nom ne peut pas être vide";
        return null;
      },
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: emailController,
      enabled: !widget.isEditing,
      decoration: InputDecoration(
        labelText: 'Email',
        prefixIcon: const Icon(Icons.email, color: Colors.blue),
        filled: true,
        fillColor: widget.isEditing ? Colors.grey[200] : Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (value) {
        if (value!.isEmpty) return "L'email ne peut pas être vide";
        if (!RegExp(r"^[a-zA-Z0-9+_.-]+@[a-zA-Z0-9.-]+\.[a-z]")
            .hasMatch(value)) {
          return "Veuillez entrer un email valide";
        }
        return null;
      },
      keyboardType: TextInputType.emailAddress,
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: phoneController,
      decoration: InputDecoration(
        labelText: 'Numéro de téléphone',
        prefixIcon: const Icon(Icons.phone, color: Colors.blue),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (value) {
        if (value!.isEmpty) return "Le numéro ne peut pas être vide";
        if (value.length != 8) return "Doit contenir 8 chiffres";
        if (!RegExp(r'^[0-9]+$').hasMatch(value)) return "Chiffres uniquement";
        return null;
      },
      keyboardType: TextInputType.phone,
    );
  }

  Widget _buildPasswordField() {
    if (!_passwordRequired) return const SizedBox();

    return TextFormField(
      obscureText: _isObscure,
      controller: passwordController,
      decoration: InputDecoration(
        labelText: 'Mot de passe',
        prefixIcon: const Icon(Icons.lock, color: Colors.blue),
        suffixIcon: IconButton(
          icon: Icon(
            _isObscure ? Icons.visibility_off : Icons.visibility,
            color: Colors.blue,
          ),
          onPressed: () => setState(() => _isObscure = !_isObscure),
        ),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: _passwordRequired
          ? (value) {
              if (value!.isEmpty) return "Le mot de passe est obligatoire";
              if (value.length < 6) return "6 caractères minimum";
              return null;
            }
          : null,
    );
  }

  Widget _buildConfirmPasswordField() {
    if (!_passwordRequired) return const SizedBox();

    return TextFormField(
      obscureText: _isObscure2,
      controller: confirmpassController,
      decoration: InputDecoration(
        labelText: 'Confirmer le mot de passe',
        prefixIcon: const Icon(Icons.lock, color: Colors.blue),
        suffixIcon: IconButton(
          icon: Icon(
            _isObscure2 ? Icons.visibility_off : Icons.visibility,
            color: Colors.blue,
          ),
          onPressed: () => setState(() => _isObscure2 = !_isObscure2),
        ),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: _passwordRequired
          ? (value) {
              if (value != passwordController.text) {
                return "Mots de passe différents";
              }
              return null;
            }
          : null,
    );
  }

  Widget _buildRoleDropdown() {
    return DropdownButtonFormField<String>(
      value: role,
      decoration: InputDecoration(
        labelText: 'Rôle',
        prefixIcon: const Icon(Icons.people, color: Colors.blue),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      items: const [
        DropdownMenuItem(value: "Patient", child: Text("Patient")),
        DropdownMenuItem(value: "Médecin", child: Text("Médecin")),
        DropdownMenuItem(value: "Admin", child: Text("Admin")),
      ],
      onChanged: (value) {
        setState(() {
          role = value!;
          if (role != "Médecin") {
            selectedDepartmentId = null;
            selectedDepartmentName = null;
            selectedSpecialtyId = null;
            selectedSpecialtyName = null;
          }
        });
      },
      validator: (value) {
        if (value == null) return "Veuillez choisir un rôle";
        return null;
      },
    );
  }

  Widget _buildDepartmentDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection("departments").snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        var departments = snapshot.data!.docs;

        return DropdownButtonFormField<String>(
          value: selectedDepartmentId,
          decoration: InputDecoration(
            labelText: 'Département',
            prefixIcon: const Icon(Icons.apartment, color: Colors.blue),
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          items: departments.map((doc) {
            return DropdownMenuItem(
              value: doc.id,
              child: Text(doc["name"]),
            );
          }).toList(),
          onChanged: (value) {
            final selectedDept =
                departments.firstWhere((doc) => doc.id == value);
            setState(() {
              selectedDepartmentId = value;
              selectedDepartmentName = selectedDept["name"];
              selectedSpecialtyId = null;
              selectedSpecialtyName = null;
            });
          },
          validator: role == "Médecin"
              ? (value) {
                  if (value == null) return "Veuillez choisir un département";
                  return null;
                }
              : null,
        );
      },
    );
  }

  Widget _buildSpecialtyDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: selectedDepartmentId != null
          ? FirebaseFirestore.instance
              .collection("specialties")
              .where("departmentId", isEqualTo: selectedDepartmentId)
              .snapshots()
          : const Stream.empty(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        var specialties = snapshot.data!.docs;

        return DropdownButtonFormField<String>(
          value: selectedSpecialtyId,
          decoration: InputDecoration(
            labelText: 'Spécialité',
            prefixIcon: const Icon(Icons.medical_services, color: Colors.blue),
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          items: specialties.map((doc) {
            return DropdownMenuItem(
              value: doc.id,
              child: Text(doc["name"]),
            );
          }).toList(),
          onChanged: (value) {
            final selectedSpec =
                specialties.firstWhere((doc) => doc.id == value);
            setState(() {
              selectedSpecialtyId = value;
              selectedSpecialtyName = selectedSpec["name"];
            });
          },
          validator: role == "Médecin"
              ? (value) {
                  if (value == null) return "Veuillez choisir une spécialité";
                  return null;
                }
              : null,
        );
      },
    );
  }

  Widget _buildRegisterButton() {
    return ElevatedButton(
      onPressed: () {
        signUp(
          emailController.text,
          passwordController.text,
          role,
          phoneController.text,
          nameController.text,
          selectedDepartmentId,
          selectedSpecialtyId,
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        padding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        elevation: 5,
      ),
      child: Text(
        widget.isEditing ? "Mettre à jour" : "S'inscrire",
        style: GoogleFonts.poppins(
          fontSize: 18,
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          _buildBackground(),
          Center(
            child: SingleChildScrollView(
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 16.0),
                    margin: const EdgeInsets.all(16.0),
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
                    child: Form(
                      key: _formkey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          _buildLogo(),
                          const SizedBox(height: 10),
                          _buildTitle(),
                          const SizedBox(height: 20),
                          _buildNameField(),
                          const SizedBox(height: 20),
                          _buildEmailField(),
                          const SizedBox(height: 20),
                          _buildPhoneField(),
                          const SizedBox(height: 20),
                          _buildPasswordField(),
                          const SizedBox(height: 20),
                          _buildConfirmPasswordField(),
                          const SizedBox(height: 20),
                          _buildRoleDropdown(),
                          if (role == "Médecin") ...[
                            const SizedBox(height: 20),
                            _buildDepartmentDropdown(),
                            const SizedBox(height: 20),
                            _buildSpecialtyDropdown(),
                          ],
                          const SizedBox(height: 20),
                          _buildRegisterButton(),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  if (showProgress)
                    const Center(
                      child: CircularProgressIndicator(color: Colors.blue),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
