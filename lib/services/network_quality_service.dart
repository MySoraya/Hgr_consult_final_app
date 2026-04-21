import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

enum NetworkQuality {
  excellent,
  good,
  fair,
  poor,
  veryPoor,
  disconnected,
}

class NetworkQualityService extends ChangeNotifier {
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  NetworkQuality _currentQuality = NetworkQuality.excellent;
  NetworkQuality get currentQuality => _currentQuality;

  String _currentMode = 'video';
  String get currentMode => _currentMode;

  NetworkQualityService() {
    _init();
  }

  void _init() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
    _startQualityMonitoring();
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.none)) {
      _currentQuality = NetworkQuality.disconnected;
    } else {
      _checkNetworkQuality();
    }
    notifyListeners();
  }

  void _checkNetworkQuality() {
    // Simuler la vérification de la qualité réseau
    // En production, utilisez des mesures réelles comme le ping, la bande passante, etc.
    _currentQuality = NetworkQuality.good;
    _adjustCallQuality();
    notifyListeners();
  }

  void _adjustCallQuality() {
    switch (_currentQuality) {
      case NetworkQuality.excellent:
      case NetworkQuality.good:
        _currentMode = 'video';
        break;
      case NetworkQuality.fair:
        _currentMode = 'audio';
        break;
      case NetworkQuality.poor:
      case NetworkQuality.veryPoor:
      case NetworkQuality.disconnected:
        _currentMode = 'chat';
        break;
    }
  }

  void _startQualityMonitoring() {
    Timer.periodic(const Duration(seconds: 5), (timer) {
      _checkNetworkQuality();
    });
  }

  Future<bool> hasGoodConnection() async {
    final results = await _connectivity.checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }
}