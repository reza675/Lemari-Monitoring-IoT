import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/sensor_provider.dart';
import 'pages/dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Ambil IP tersimpan, kalau tidak ada pakai default (misal 192.168.1.5)
  final savedIp = prefs.getString('server_ip') ?? '192.168.1.5';
  // Susun URL WebSocket
  final String dynamicUrl = 'ws://$savedIp:3000';
  
  print("Menjalankan aplikasi dengan server: $dynamicUrl");

  runApp(MyApp(serverUrl: dynamicUrl));
}


class MyApp extends StatelessWidget {
  final String serverUrl;
  const MyApp({super.key, required this.serverUrl});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider dibuat menggunakan URL yang dinamis tadi
        ChangeNotifierProvider(create: (_) => SensorProvider(serverUrl: serverUrl)),
      ],
      child: MaterialApp(
        title: 'IoT Lemari Pendingin',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const DashboardPage(),
      ),
    );
  }
}