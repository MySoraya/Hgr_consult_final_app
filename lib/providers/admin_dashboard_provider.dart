import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminDashboardProvider extends ChangeNotifier {
  int _appointmentCount = 0;
  int _patientCount = 0;
  int _doctorCount = 0;
  bool _isLoading = true;

  int get appointmentCount => _appointmentCount;
  int get patientCount => _patientCount;
  int get doctorCount => _doctorCount;
  bool get isLoading => _isLoading;

  AdminDashboardProvider() {
    _initializeStreams();
  }

  void _initializeStreams() {
    // Stream for appointments count
    FirebaseFirestore.instance
        .collection('appointments')
        .snapshots()
        .listen((snapshot) {
      _appointmentCount = snapshot.docs.length;
      notifyListeners();
    });

    // Stream for patients count (users with role 'Patient')
    FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'Patient')
        .snapshots()
        .listen((snapshot) {
      _patientCount = snapshot.docs.length;
      notifyListeners();
    });

    // Stream for doctors count (users with role 'Medecin')
    FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'Médecin')
        .snapshots()
        .listen((snapshot) {
      _doctorCount = snapshot.docs.length;
      notifyListeners();
    });

    // Update loading state after initial fetch
    Future.delayed(Duration.zero, () {
      _isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    // Cancel any subscriptions if needed
    super.dispose();
  }
}
