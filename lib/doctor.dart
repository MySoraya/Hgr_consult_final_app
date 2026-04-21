import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'messaging_page.dart';
import 'profile_page.dart';
import 'settings_page.dart';
import 'doctor_directory_page.dart';
import 'history_medecin_page.dart';
import 'teleconsultation_list_page.dart'; // AJOUTÉ

class Doctor extends StatefulWidget {
  final String doctorId;

  const Doctor({super.key, required this.doctorId});

  @override
  _DoctorState createState() => _DoctorState();
}

class _DoctorState extends State<Doctor> {
  int _selectedIndex = 0;
  bool isLoading = true;
  String doctorName = "Chargement...";
  bool _isDarkMode = false;
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [];
    _fetchUserPhoneNumber();
  }

  Future<void> _fetchUserPhoneNumber() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final name = userDoc.data()?['name'] as String?;
          if (name != null) {
            setState(() {
              doctorName = name;
              _pages = [
                DashboardPage(doctorId: doctorName),
                HistoryPage(),
                MessagingPage(currentDoctorId: doctorName),
                DoctorDirectoryPage(),
                ProfilePage(),
                SettingsPage(),
                const DoctorTeleconsultationPage(), // AJOUTÉ
              ];
              isLoading = false;
            });
            print("Numéro de téléphone récupéré : $name");
          } else {
            setState(() {
              doctorName = "Numéro non disponible";
              isLoading = false;
            });
            print("Aucun numéro trouvé.");
          }
        } else {
          setState(() {
            doctorName = "Utilisateur non trouvé";
            isLoading = false;
          });
          print("Document utilisateur non trouvé.");
        }
      } catch (e) {
        setState(() {
          doctorName = "Erreur de chargement";
          isLoading = false;
        });
        print("Erreur récupération numéro : $e");
      }
    } else {
      setState(() {
        doctorName = "Utilisateur non connecté";
        isLoading = false;
      });
      print("Aucun utilisateur connecté.");
    }
  }

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
      appBar: AppBar(
        title: Text(
          "Tableau de bord - $doctorName ",
          style:
          TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue[900],
        centerTitle: true,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(
              _isDarkMode ? Icons.dark_mode : Icons.light_mode,
              color: Colors.white,
            ),
            onPressed: _toggleTheme,
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue[900],
        unselectedItemColor: Colors.grey[600],
        backgroundColor: _isDarkMode ? Colors.black : Colors.white,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Accueil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_available),
            label: 'Rendez-vous',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.message),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Répertoire',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
          BottomNavigationBarItem( // AJOUTÉ
            icon: Icon(Icons.video_call_outlined),
            activeIcon: Icon(Icons.video_call),
            label: 'Téléconsult.',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final String doctorId;

  const DashboardPage({super.key, required this.doctorId});

  @override
  _DashboardPageState createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  bool _isDateFormattingInitialized = false;
  int _maxAppointmentsPerDay = 10;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR', null).then((_) {
      setState(() {
        _isDateFormattingInitialized = true;
      });
      _fetchMaxAppointmentsPerDay();
    }).catchError((error) {
      print("Erreur initialisation données localisation : $error");
    });
  }

  Future<void> _fetchMaxAppointmentsPerDay() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('doctors')
          .where('telephone', isEqualTo: widget.doctorId)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data();
        if (data.containsKey('maxAppointmentsPerDay')) {
          setState(() {
            _maxAppointmentsPerDay = data['maxAppointmentsPerDay'] as int;
            _controller.text = _maxAppointmentsPerDay.toString();
          });
        }
      }
    } catch (e) {
      print("Erreur récupération quota rendez-vous : $e");
    }
  }

  Future<void> _updateMaxAppointmentsPerDay() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('doctors')
          .where('telephone', isEqualTo: widget.doctorId)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('doctors')
            .doc(querySnapshot.docs.first.id)
            .update({'maxAppointmentsPerDay': _maxAppointmentsPerDay});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quota mis à jour')),
        );
      }
    } catch (e) {
      print("Erreur mise à jour quota rendez-vous : $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de la mise à jour')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    if (!_isDateFormattingInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateAppointmentDialog(context),
        child: const Icon(Icons.add),
        backgroundColor: Colors.blue[900],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Bonjour, Dr ${widget.doctorId} ",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.blue[900],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nombre maximal de rendez-vous par jour',
              ),
              onChanged: (value) {
                setState(() {
                  _maxAppointmentsPerDay = int.tryParse(value) ?? 10;
                });
              },
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _updateMaxAppointmentsPerDay,
              child: const Text('Mettre à jour le quota'),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 10,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      "Calendrier des rendez-vous",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : Colors.blue[900],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TableCalendar(
                      focusedDay: _focusedDay,
                      firstDay: DateTime(2000),
                      lastDay: DateTime(2050),
                      calendarFormat: CalendarFormat.month,
                      selectedDayPredicate: (day) {
                        return isSameDay(_selectedDay, day);
                      },
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                        });
                      },
                      calendarStyle: CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: Colors.blue[900],
                          shape: BoxShape.circle,
                        ),
                        selectedDecoration: BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Rendez-vous du ${DateFormat('EEE M/d/y', 'fr_FR').format(_selectedDay)}",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('doctorId', isEqualTo: widget.doctorId)
                  .where('date',
                  isGreaterThanOrEqualTo: DateTime(_selectedDay.year,
                      _selectedDay.month, _selectedDay.day))
                  .where('date',
                  isLessThan: DateTime(_selectedDay.year,
                      _selectedDay.month, _selectedDay.day + 1))
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  print("Erreur Firestore : ${snapshot.error}");
                  return Center(child: Text('Erreur: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  print(
                      "Aucun rendez-vous trouvé pour doctorId : ${widget.doctorId}");
                  return Text("Aucun rendez-vous",
                      style: TextStyle(fontSize: 16, color: Colors.grey));
                }

                final appointments = snapshot.data!.docs;
                print("Nombre de rendez-vous trouvés : ${appointments.length}");
                appointments.sort((a, b) {
                  final dateA = (a['date'] as Timestamp).toDate();
                  final dateB = (b['date'] as Timestamp).toDate();
                  return dateA.compareTo(dateB);
                });

                return Column(
                  children: appointments.map((doc) {
                    final appointment = doc.data() as Map<String, dynamic>;
                    final date = (appointment['date'] as Timestamp).toDate();
                    final patientName =
                        appointment['patientName'] ?? 'Nom inconnu';
                    final status = appointment['status'] ?? 'Statut inconnu';

                    return ListTile(
                      leading:
                      Icon(Icons.event, color: _getStatusColor(status)),
                      title: Text(
                          "${DateFormat('HH:mm').format(date)} - $patientName"),
                      subtitle: Text("Statut: $status"),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'validé':
        return Colors.green;
      case 'refusé':
        return Colors.red;
      case 'reporté':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  Future<void> _showCreateAppointmentDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    String patientName = '';
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    String comments = '';

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Créer un rendez-vous'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    decoration:
                    const InputDecoration(labelText: 'Nom du patient'),
                    onChanged: (value) => patientName = value,
                    validator: (value) =>
                    value!.isEmpty ? 'Ce champ est obligatoire' : null,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2101),
                      );
                      if (date != null) {
                        selectedDate = date;
                      }
                    },
                    child: const Text('Choisir la date'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null) {
                        selectedTime = time;
                      }
                    },
                    child: const Text('Choisir l\'heure'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration:
                    const InputDecoration(labelText: 'Commentaires'),
                    onChanged: (value) => comments = value,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final appointmentDateTime = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    selectedTime.hour,
                    selectedTime.minute,
                  );

                  // Validation du nombre de rendez-vous
                  final appointmentsSnapshot = await FirebaseFirestore.instance
                      .collection('appointments')
                      .where('doctorId', isEqualTo: widget.doctorId)
                      .where('date',
                      isGreaterThanOrEqualTo: DateTime(selectedDate.year,
                          selectedDate.month, selectedDate.day))
                      .where('date',
                      isLessThan: DateTime(selectedDate.year,
                          selectedDate.month, selectedDate.day + 1))
                      .get();

                  if (appointmentsSnapshot.docs.length >=
                      _maxAppointmentsPerDay) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Le quota de rendez-vous pour ce jour est atteint')),
                    );
                    return; // Empêche la création du rendez-vous
                  }

                  await FirebaseFirestore.instance
                      .collection('appointments')
                      .add({
                    'doctorId': widget.doctorId,
                    'patientName': patientName,
                    'date': appointmentDateTime,
                    'comments': comments,
                    'status': 'planifié',
                  });

                  Navigator.pop(context);
                }
              },
              child: const Text('Créer'),
            ),
          ],
        );
      },
    );
  }
}