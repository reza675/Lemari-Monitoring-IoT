import 'package:flutter/foundation.dart';
import '../models/sensor_data.dart';
import '../services/websocket_service.dart';
import '../services/notification_service.dart';
import 'dart:async';

class SensorProvider with ChangeNotifier {
  final WebSocketService _wsService;
  final NotificationService _notificationService = NotificationService();

  SensorData? _currentData;
  final List<SensorData> _history = [];
  bool _isConnected = false;
  String? _errorMessage;

  bool _isListening = false;

  // Untuk tracking notifikasi agar tidak spam
  DateTime? _lastSuhuAlert;
  DateTime? _lastPintuAlert;
  final Duration _alertCooldown = const Duration(minutes: 2);

  SensorProvider({required String serverUrl})
      : _wsService = WebSocketService(serverUrl: serverUrl) {
    // dimatiin biar aplikasi tidak hang saat start awal.
    // _initialize(); 
  }

  SensorData? get currentData => _currentData;
  List<SensorData> get history => List.unmodifiable(_history);
  bool get isConnected => _isConnected;
  String? get errorMessage => _errorMessage;

  Future<void> _initialize() async {
    if (!_isListening) {
      await _notificationService.initialize();

      _wsService.dataStream.listen(
        (data) {
          _currentData = data;
          _addToHistory(data);
          _isConnected = true;
          _errorMessage = null;
          _checkAlerts(data);
          notifyListeners();
        },
        onError: (error) {
          _errorMessage = 'Connection error: $error';
          _isConnected = false;
          notifyListeners();
        },
      );

      _isListening = true;
    }

    _wsService.connect();
  }

  void _addToHistory(SensorData data) {
    _history.insert(0, data);
    if (_history.length > 100) {
      _history.removeLast();
    }
  }

  void _checkAlerts(SensorData data) {
    final now = DateTime.now();

    // Alert suhu tidak normal
    if (!data.isSuhuNormal) {
      if (_lastSuhuAlert == null ||
          now.difference(_lastSuhuAlert!) > _alertCooldown) {
        _notificationService.showSuhuAlert(data.suhu);
        _lastSuhuAlert = now;
      }
    }

    // Alert pintu terbuka dan buzzer menyala
    if (data.isPintuTerbuka && data.isBuzzerOn) {
      if (_lastPintuAlert == null ||
          now.difference(_lastPintuAlert!) > _alertCooldown) {
        _notificationService.showPintuAlert();
        _lastPintuAlert = now;
      }
    }
  }

  // void openDoor() {
  //   _wsService.sendCommand('BUKA_SERVO');
  // }

  void closeDoor() {
    _wsService.sendCommand('TUTUP_PAKSA');
  }

  void reconnect() {
    _initialize();
  }

  @override
  void dispose() {
    _wsService.dispose();
    super.dispose();
  }
} 