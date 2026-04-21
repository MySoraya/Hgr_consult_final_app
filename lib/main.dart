import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // Import pour Firebase
import 'package:hgr_consult/features/doctor_dashboard/presentation/doctor_dashboard_page.dart';
import 'package:hgr_consult/features/auth/presentation/login_page.dart';
import 'package:hgr_consult/features/admin_dashboard/presentation/admin_dashboard_page.dart';
import 'package:hgr_consult/features/auth/presentation/register_page.dart';
import 'package:hgr_consult/features/patient_dashboard/presentation/patient_dashboard_page.dart';
import 'splash_screen_widget.dart'; // Splash Screen
import 'firebase_options.dart'; // Configuration Firebase générée automatiquement
import 'homepage_widget.dart'; // Page d'accueil
import 'package:hgr_consult/features/teleconsultation/presentation/teleconsultation_list_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialisation de Firebase avec les options correctes pour chaque plateforme
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Erreur lors de l\'initialisation de Firebase : $e');
  }

  // Démarrage de l'application
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: Colors.blue[900], // Couleur principale de l'application
      ),
      initialRoute: '/splash', // Route initiale vers le splash screen
      routes: {
        '/splash': (context) => const SplashScreenWidget(),
        '/home': (context) => const HomepageWidget(),
        '/login': (context) => const LoginPage(),
        '/register': (context) => const Register(), // Nom de route cohérent
        // '/splash': (context) => const SplashScreenWidget(), // Splash Screen
        // '/home': (context) => const HomepageWidget(), // Page d'accueil
        // '/login': (context) => const LoginPage(), // Page de connexion
        // '/register': (context) => const Register(), // Page d'inscription
        // Les routes pour les tableaux de bord
        '/dashboard': (context) => const Patient(
          patientId: 'patientId',
        ),
        '/dashboard0': (context) => const AdminDashboard(
          adminId: 'adminId',
        ),
        '/dashboard2': (context) => const Doctor(
          doctorId: 'doctorId',
        ),
        '/mes-teleconsultations-patient': (_) => const PatientTeleconsultationPage(), // AJOUTÉ
        '/mes-teleconsultations-medecin': (_) => const DoctorTeleconsultationPage(), // AJOUTÉ
      },
    );
  }
}