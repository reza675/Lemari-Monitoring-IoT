import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/sensor_provider.dart';
import 'pages/dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Ambil HANYA IP Address (contoh: 10.150.254.187)
  final savedIp = prefs.getString('server_ip') ?? '10.150.254.187';

  print("Menjalankan aplikasi dengan Target IP: $savedIp");

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(MyApp(ipAddress: savedIp));
}

class MyApp extends StatelessWidget {
  final String ipAddress;

  const MyApp({super.key, required this.ipAddress});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Masukkan IP ke provider
        ChangeNotifierProvider(
          create: (_) => SensorProvider(ipAddress: ipAddress)..initialize(),
        ),
      ],
      child: MaterialApp(
        title: 'IoT Lemari Pendingin',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2196F3),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF5F7FA),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            color: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: true,
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          iconTheme: const IconThemeData(size: 24),
        ),
        home: const DashboardPage(),
      ),
    );
  }
}
