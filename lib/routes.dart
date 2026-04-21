import 'package:flutter/material.dart';
import 'package:hgr_consult/appointment_page.dart';
import 'package:hgr_consult/patient.dart';
import 'login.dart';
import 'register.dart';
import 'history_page.dart';
import 'medical_record_page.dart';
import 'messaging_page.dart';
import 'admin_dashboard.dart'; // Dashboard pour admin
import 'doctor.dart'; // Dashboard pour médecin
// Dashboard pour patient

class Routes {
  static const String login = '/login';
  static const String register = '/register';
  static const String appointment = '/appointment';
  static const String history = '/history';
  static const String medicalRecord = '/medicalRecord';
  static const String messaging = '/messaging';
  static const String dashboard = '/dashboard';

  // Ajout d'une variable pour stocker le rôle utilisateur
  static String userRole = ""; // admin, doctor, patient

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case register:
        return MaterialPageRoute(builder: (_) => const Register());
      case appointment:
        return MaterialPageRoute(builder: (_) => AppointmentPage());
      case history:
        return MaterialPageRoute(builder: (_) => HistoryPage());
      case medicalRecord:
        return MaterialPageRoute(builder: (_) => MedicalRecordPage());
      case messaging:
        return MaterialPageRoute(
            builder: (_) => MessagingPage(
                  currentDoctorId: '',
                ));
      case dashboard:
        return _redirectToDashboard();
      default:
        return MaterialPageRoute(builder: (_) => const LoginPage());
    }
  }

  // Méthode privée pour rediriger vers le bon dashboard
  static Route<dynamic> _redirectToDashboard() {
    if (userRole == "admin") {
      return MaterialPageRoute(
          builder: (_) => const AdminDashboard(
                adminId: '',
              ));
    } else if (userRole == "doctor") {
      return MaterialPageRoute(
          builder: (_) => const Doctor(
                doctorId: '',
              ));
    } else {
      return MaterialPageRoute(
          builder: (_) => const Patient(
                patientId: '',
              ));
    }
  }
}
