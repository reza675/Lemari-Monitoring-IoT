import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sensor_data.dart';
import '../services/websocket_service.dart';
import '../services/notification_service.dart';
import 'dart:async';

class SensorProvider with ChangeNotifier {
  late WebSocketService _wsService;
  final NotificationService _notificationService = NotificationService();

  //simpan IP untuk kebutuhan request API HTTP
  final String ipAddress; 
  final String _port = "3000";

  SensorData? _currentData;
  List<SensorData> _history = [];
  
  bool _isConnected = false;
  bool _isHistoryLoading = false;
  String? _errorMessage;
  bool _isListening = false;

  // Tracking notifikasi
  DateTime? _lastSuhuAlert;
  DateTime? _lastPintuAlert;
  final Duration _alertCooldown = const Duration(minutes: 2);

  SensorProvider({required this.ipAddress}) {
    // URL WebSocket
    String wsUrl = 'ws://$ipAddress:$_port';
    _wsService = WebSocketService(serverUrl: wsUrl);
  }

  SensorData? get currentData => _currentData;
  List<SensorData> get history => List.unmodifiable(_history);
  bool get isConnected => _isConnected;
  bool get isHistoryLoading => _isHistoryLoading;
  String? get errorMessage => _errorMessage;

  // Fungsi utama untuk inisialisasi
  Future<void> initialize() async {
    await fetchHistoryFromApi();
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

  Future<void> fetchHistoryFromApi() async {
    _isHistoryLoading = true;
    // notifyListeners(); // jika ingin menampilkan loading spinner
    final url = Uri.parse('http://$ipAddress:$_port/api/sensor/history?limit=50');
    
    try {
      print("[API] Mengambil history dari: $url");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        
        if (jsonResponse['success'] == true) {
          final List<dynamic> dataList = jsonResponse['data'];
          _history = dataList.map((jsonItem) => SensorData.fromJson(jsonItem)).toList();
          
          if (_history.isNotEmpty) {
            _currentData = _history.first;
          }

          print("[API] Berhasil memuat ${_history.length} data history.");
        }
      } else {
        print("[API] Gagal: ${response.statusCode}");
      }
    } catch (e) {
      print("[API] Error fetch history: $e");
    } finally {
      _isHistoryLoading = false;
      notifyListeners();
    }
  }

  void _addToHistory(SensorData data) {
    _history.insert(0, data);
    if (_history.length > 100) {
      _history.removeLast();
    }
  }

  void _checkAlerts(SensorData data) {
    final now = DateTime.now();
    // 1. Cek Suhu BAHAYA (>= 35)
    if (data.isSuhuBahaya) {
       if (_lastSuhuAlert == null ||
          now.difference(_lastSuhuAlert!) > _alertCooldown) {
        _notificationService.showCriticalAlert(data.suhu); 
        
        _lastSuhuAlert = now;
      }
    } 
    // 2. Cek Suhu Warning 
    else if (!data.isSuhuNormal) {
      if (_lastSuhuAlert == null ||
          now.difference(_lastSuhuAlert!) > _alertCooldown) {
        
        _notificationService.showSuhuAlert(data.suhu);
        
        _lastSuhuAlert = now;
      }
    }
    // 3. Cek Pintu
    if (data.isPintuTerbuka && data.isBuzzerOn) {
      if (_lastPintuAlert == null ||
          now.difference(_lastPintuAlert!) > _alertCooldown) {
        _notificationService.showPintuAlert();
        _lastPintuAlert = now;
      }
    }
  }
  Future<void> controlDoor(String action) async {
    // Validasi input
    if (action != 'BUKA' && action != 'TUTUP') return;

    final url = Uri.parse('http://$ipAddress:$_port/api/control/servo');
    try {
       await http.post(
         url, 
         headers: {"Content-Type": "application/json"},
         body: jsonEncode({"action": action})
       );
       print("[API] Perintah $action dikirim via HTTP");
    } catch (e) {
       print("[API] Gagal kirim perintah: $e");
       // Fallback ke WebSocket jika HTTP gagal
       // Pastikan logika websocket_service juga mendukung string dinamis ini
       _wsService.sendCommand(action == 'TUTUP' ? 'TUTUP_PAKSA' : 'BUKA_PAKSA');
    }
  }

  void reconnect() {
    _wsService.dispose(); 
    initialize();
  }

  @override
  void dispose() {
    _wsService.dispose();
    super.dispose();
  }
}