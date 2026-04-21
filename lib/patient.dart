import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
//import 'package:mapbox_gl/mapbox_gl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'appointment_page.dart';
import 'history_page.dart';
import 'medical_record_page.dart';
import 'profile_page.dart';
import 'settings_page.dart';
import 'teleconsultation_list_page.dart'; // AJOUTÉ

class Patient extends StatefulWidget {
  final String patientId;

  const Patient({super.key, required this.patientId});

  @override
  _PatientState createState() => _PatientState();
}

class _PatientState extends State<Patient> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  String _patientName = "";
  String _nextAppointmentTitle = "Chargement...";
  String _nextAppointmentDate = "";
  String _nextAppointmentDoctor = "";
  String _nextAppointmentLocation = "";
  bool _isDarkMode = false;
  // late MapboxMapController _mapController;
  final String _mapboxToken = 'YOUR_MAPBOX_TOKEN';

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _initializePages();
    _loadInitialData();
    _fetchPatientData();
  }

  void _initializePages() {
    _pages = [
      DashboardPage(
        patientName: _patientName,
        nextAppointment: _nextAppointmentTitle,
        nextAppointmentDate: _nextAppointmentDate,
        nextAppointmentDoctor: _nextAppointmentDoctor,
        nextAppointmentLocation: _nextAppointmentLocation,
        mapboxToken: _mapboxToken,
      ),
      const AppointmentPage(),
      const HistoryPage(),
      const MedicalRecordPage(),
      const ProfilePage(),
      const SettingsPage(),
      const PatientTeleconsultationPage(), // AJOUTÉ
    ];
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchPatientData(),
      _fetchNextAppointment(),
    ]);
  }

  Future<void> _fetchPatientData() async {
    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data()!;
        setState(() {
          _patientName =
              data['name'] ?? data['email']?.split('@').first ?? 'Patient';
        });
      }
    } catch (e) {
      debugPrint('Error fetching patient data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchNextAppointment() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('date', descending: false)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final appointment = snapshot.docs.first.data();
        if (mounted) {
          setState(() {
            _nextAppointmentTitle = "Prochain rendez-vous";
            _nextAppointmentDate = appointment['date'] ?? "Date non spécifiée";
            _nextAppointmentDoctor =
                appointment['doctorName'] ?? "Médecin non spécifié";
            _nextAppointmentLocation =
                appointment['location'] ?? "Lieu non spécifié";
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching appointments: $e');
    }
  }

  void _toggleTheme() {
    setState(() => _isDarkMode = !_isDarkMode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = _buildTheme();

    return MaterialApp(
      theme: theme,
      debugShowCheckedModeBanner: false,
      home: _isLoading ? _buildLoadingScreen() : _buildMainScreen(),
    );
  }

  ThemeData _buildTheme() {
    return _isDarkMode
        ? ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: const Color(0xFF6C5CE7),
              secondary: const Color(0xFF00CEFF),
              surface: Colors.grey[900]!,
              background: Colors.grey[900]!,
            ),
            scaffoldBackgroundColor: Colors.grey[900],
          )
        : ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C5CE7),
              secondary: Color(0xFF00CEFF),
            ),
            scaffoldBackgroundColor: Colors.grey[50],
          );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
            ),
            const SizedBox(height: 20),
            Text(
              " votre espace...",
              style: TextStyle(
                color: _isDarkMode ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainScreen() {
    return Scaffold(
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.grey[50],
      appBar: _buildAppBar(),
      body: _pages[_selectedIndex],
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircleAvatar(
          backgroundColor: const Color(0xFF6C5CE7).withOpacity(0.1),
          child: const Icon(
            Icons.person,
            color: Color(0xFF6C5CE7),
          ),
        ),
      ),
      title: RichText(
        text: TextSpan(
          text: "Bonjour, ",
          style: TextStyle(
            fontSize: 18,
            color: _isDarkMode ? Colors.white : Colors.black,
          ),
          children: [
            TextSpan(
              text: _patientName.split(' ').first,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5CE7),
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          color: _isDarkMode ? Colors.white : Colors.grey[800],
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.grey[850] : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF6C5CE7),
          unselectedItemColor: Colors.grey,
          backgroundColor: Colors.transparent,
          elevation: 0,
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          items: _buildBottomNavItems(),
        ),
      ),
    );
  }

  List<BottomNavigationBarItem> _buildBottomNavItems() {
    return [
      _buildBottomNavItem(
        icon: Icons.home_outlined,
        label: 'Accueil',
        index: 0,
      ),
      _buildBottomNavItem(
        icon: Icons.calendar_today_outlined,
        label: 'RDV',
        index: 1,
      ),
      _buildBottomNavItem(
        icon: Icons.history_outlined,
        label: 'Historique',
        index: 2,
      ),
      _buildBottomNavItem(
        icon: Icons.medical_information_outlined,
        label: 'Dossier',
        index: 3,
      ),
      _buildBottomNavItem(
        icon: Icons.person_outlined,
        label: 'Profil',
        index: 4,
      ),
      _buildBottomNavItem(
        icon: Icons.video_call_outlined,
        activeIcon: Icons.video_call,
        label: 'Téléconsult.',
        index: 6,
      ),
      _buildBottomNavItem(
        icon: Icons.person_outlined,
        label: 'parametres',
        index: 5,
      ),
    ];
  }

  BottomNavigationBarItem _buildBottomNavItem({
    required IconData icon,
    IconData? activeIcon,
    required String label,
    required int index,
  }) {
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _selectedIndex == index
              ? const Color(0xFF6C5CE7).withOpacity(0.1)
              : Colors.transparent,
        ),
        child: Icon(
          icon,
          size: 22,
          color:
              _selectedIndex == index ? const Color(0xFF6C5CE7) : Colors.grey,
        ),
      ),
      activeIcon: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF6C5CE7).withOpacity(0.1),
        ),
        child: Icon(
          activeIcon ?? icon,
          size: 22,
          color: const Color(0xFF6C5CE7),
        ),
      ),
      label: label,
    );
  }
}

class DashboardPage extends StatefulWidget {
  final String patientName;
  final String nextAppointment;
  final String nextAppointmentDate;
  final String nextAppointmentDoctor;
  final String nextAppointmentLocation;
  final String mapboxToken;

  const DashboardPage({
    super.key,
    required this.patientName,
    required this.nextAppointment,
    required this.nextAppointmentDate,
    required this.nextAppointmentDoctor,
    required this.nextAppointmentLocation,
    required this.mapboxToken,
  });

  @override
  _DashboardPageState createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // late MapboxMapController _mapController;
  bool _isMapLoading = true;

  final List<Map<String, dynamic>> _serviceItems = [
    {
      'icon': Icons.video_call_outlined,
      'label': 'Téléconsultation',
      'color': Colors.blue,
    },
    {
      'icon': Icons.medical_services_outlined,
      'label': 'Médecins',
      'color': Colors.green,
    },
    {
      'icon': Icons.local_pharmacy_outlined,
      'label': 'Pharmacie',
      'color': Colors.orange,
    },
    {
      'icon': Icons.science_outlined,
      'label': 'Laboratoire',
      'color': Colors.purple,
    },
    {
      'icon': Icons.emergency_outlined,
      'label': 'Pharmacies de garde de Niamey',
      'color': Colors.red,
      'isSpecial': true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          _buildWelcomeSection(isDarkMode),
          const SizedBox(height: 20),
          _buildAppointmentCard(context),
          const SizedBox(height: 20),
          _buildMapSection(isDarkMode),
          const SizedBox(height: 20),
          _buildServicesSection(isDarkMode),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Bienvenue, ${widget.patientName.split(' ').first}",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          "Comment allez-vous aujourd'hui ?",
          style: TextStyle(
            fontSize: 16,
            color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6C5CE7),
            Color(0xFF00CEFF),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C5CE7).withOpacity(0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAppointmentHeader(),
            const SizedBox(height: 20),
            _buildAppointmentDetails(),
            const SizedBox(height: 20),
            _buildViewAllAppointmentsButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.calendar_today,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          widget.nextAppointment,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentDetails() {
    return Column(
      children: [
        _buildAppointmentDetailItem(
          Icons.person_outline,
          "Docteur",
          widget.nextAppointmentDoctor,
          true,
        ),
        const SizedBox(height: 12),
        _buildAppointmentDetailItem(
          Icons.calendar_today,
          "Date",
          widget.nextAppointmentDate,
          true,
        ),
        const SizedBox(height: 12),
        _buildAppointmentDetailItem(
          Icons.location_on_outlined,
          "Adresse",
          widget.nextAppointmentLocation,
          true,
        ),
      ],
    );
  }

  Widget _buildAppointmentDetailItem(
    IconData icon,
    String label,
    String value,
    bool isWhite,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: isWhite ? Colors.white : const Color(0xFF6C5CE7),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color:
                    isWhite ? Colors.white.withOpacity(0.8) : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isWhite ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildViewAllAppointmentsButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AppointmentPage()),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF6C5CE7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 2,
        ),
        child: const Text(
          "Voir tous les rendez-vous",
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMapSection(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Localisation de l'hopitale",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: buildOpenStreetMap(), //_buildMapBox(),
          ),
        ),
      ],
    );
  }

  Widget buildOpenStreetMap() {
    return FlutterMap(
        options: MapOptions(
          //initialCenter: LatLng(2.0916191256768757, 13.587055571376933),
          initialZoom: 11,
          interactionOptions:
              const InteractionOptions(flags: ~InteractiveFlag.doubleTapZoom),
        ),
        children: [
          openStreetMapTileLayer,
          MarkerLayer(markers: [
            Marker(
                point: LatLng(13.587055571376933, 2.0916191256768757),
                width: 60,
                height: 60,
                alignment: Alignment.centerLeft,
                child: Icon(
                  Icons.location_pin,
                  size: 60,
                  color: Colors.green,
                ))
          ]),
        ]);
  }

  TileLayer get openStreetMapTileLayer => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'dev.fleaflet.flutter_map.exemple',
      );
  /* Widget _buildMapBox() {
    if (_isMapLoading) {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
          ),
        ),
      );
    }

    return MapboxMap(
      accessToken: widget.mapboxToken,
      initialCameraPosition: const CameraPosition(
        target: LatLng(48.8566, 2.3522), // Paris par défaut
        zoom: 14,
      ),
      onMapCreated: (controller) {
        setState(() {
          _mapController = controller;
          _isMapLoading = false;
        });
        _addMapMarker();
      },
      styleString: Theme.of(context).brightness == Brightness.dark
          ? 'mapbox://styles/mapbox/dark-v10'
          : 'mapbox://styles/mapbox/light-v10',
    );
  }

  void _addMapMarker() {
    _mapController.addSymbol(
      SymbolOptions(
        geometry: const LatLng(48.8566, 2.3522),
        iconImage: "hospital-15",
        textField: widget.nextAppointmentDoctor,
        textOffset: const Offset(0, 1.5),
      ),
    );
  }*/

  Widget _buildServicesSection(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Nos Services médicaux",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 15),
        _buildServicesGrid(),
      ],
    );
  }

  Widget _buildServicesGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      childAspectRatio: 0.8,
      children: _serviceItems.map((item) => _buildServiceItem(item)).toList(),
    );
  }

  Widget _buildServiceItem(Map<String, dynamic> service) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () async {
        if (service['label'] == 'les Pharmacies de garde de Niamey') {
          final loadingDialog = showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
              ),
            ),
          );

          await _openPharmacyWebsite();

          if (mounted) {
            Navigator.pop(context);
          }
        }
      },
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey[800] : Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
              border: service['isSpecial'] == true
                  ? Border.all(color: Colors.red, width: 2)
                  : null,
            ),
            child: Center(
              child: Icon(
                service['icon'],
                size: 30,
                color: service['color'],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            service['label'],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPharmacyWebsite() async {
    const url = 'https://pharmacies.msmcubecorp.com/de_garde_niamey.php';
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_blank',
        );
      } else {
        throw 'Impossible d\'ouvrir l\'URL';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
