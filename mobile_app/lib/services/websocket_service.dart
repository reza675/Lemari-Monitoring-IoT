import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/sensor_data.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  final StreamController<SensorData> _dataController =
      StreamController<SensorData>.broadcast();
  final String serverUrl;
  Timer? _reconnectTimer;
  bool _isConnecting = false;

  Stream<SensorData> get dataStream => _dataController.stream;
  bool get isConnected => _channel != null;

  WebSocketService({required this.serverUrl});

  void connect() {
    if (_isConnecting) return;
    _isConnecting = true;

    try {
      print('[WebSocket] Connecting to $serverUrl');
      _channel = WebSocketChannel.connect(Uri.parse(serverUrl));

      _channel!.stream.listen(
        (message) {
          try {
            final data = jsonDecode(message);
            final sensorData = SensorData.fromJson(data);
            _dataController.add(sensorData);
            print(
              '[WebSocket] Data received: Suhu ${sensorData.suhu}°C, Pintu ${sensorData.pintu}',
            );
          } catch (e) {
            print('[WebSocket] Error parsing data: $e');
          }
        },
        onError: (error) {
          print('[WebSocket] Error: $error');
          _reconnect();
        },
        onDone: () {
          print('[WebSocket] Connection closed');
          _reconnect();
        },
      );

      _isConnecting = false;
    } catch (e) {
      print('[WebSocket] Connection failed: $e');
      _isConnecting = false;
      _reconnect();
    }
  }

  void _reconnect() {
    _channel = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      print('[WebSocket] Attempting to reconnect...');
      connect();
    });
  }

  void sendCommand(String command) {
    if (_channel != null) {
      final message = jsonEncode({'perintah': command});
      _channel!.sink.add(message);
      print('[WebSocket] Sent command: $command');
    } else {
      print('[WebSocket] Cannot send command, not connected');
    }
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _dataController.close();
  }
}
