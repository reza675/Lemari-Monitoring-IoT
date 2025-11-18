import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sensor_provider.dart';
import '../models/sensor_data.dart';
import 'history_page.dart';
import 'settings_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Lemari Pendingin'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Ganti IP Server",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ).then((value) {
                // 'value' adalah true jika user menekan tombol Simpan
                if (value == true) {
                   // Beritahu user untuk restart aplikasi
                   showDialog(
                     context: context,
                     builder: (ctx) => AlertDialog(
                       title: const Text("Pengaturan Disimpan"),
                       content: const Text("Mohon tutup aplikasi sepenuhnya dan buka kembali agar IP baru aktif."),
                       actions: [
                         TextButton(
                           onPressed: () => Navigator.pop(ctx),
                           child: const Text("OK"),
                         )
                       ],
                     ),
                   );
                }
              });
            },
          ),
          Consumer<SensorProvider>(
            builder: (context, provider, _) {
              return IconButton(
                icon: Icon(
                  provider.isConnected ? Icons.cloud_done : Icons.cloud_off,
                ),
                onPressed: () {
                  if (!provider.isConnected) {
                    provider.reconnect();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mencoba menyambung ulang...'),
                      ),
                    );
                  }
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryPage()),
              );
            },
          ),
        ],
      ),
      body: Consumer<SensorProvider>(
        builder: (context, provider, _) {
          if (provider.currentData == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Menghubungkan ke server...'),
                ],
              ),
            );
          }

          final data = provider.currentData!;

          return RefreshIndicator(
            onRefresh: () async {
              provider.reconnect();
              await Future.delayed(const Duration(seconds: 1));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Card
                  _buildStatusCard(provider),
                  const SizedBox(height: 16),

                  // Temperature Card
                  _buildTemperatureCard(data),
                  const SizedBox(height: 16),

                  // Door Status Card
                  _buildDoorStatusCard(data, provider),
                  const SizedBox(height: 16),

                  // Buzzer Status Card
                  _buildBuzzerStatusCard(data),
                  const SizedBox(height: 16),

                  // Control Panel
                  _buildControlPanel(provider),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(SensorProvider provider) {
    return Card(
      color: provider.isConnected ? Colors.green[50] : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              provider.isConnected ? Icons.check_circle : Icons.error,
              color: provider.isConnected ? Colors.green : Colors.red,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider.isConnected ? 'Terhubung' : 'Terputus',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (provider.currentData != null)
                    Text(
                      'Terakhir update: ${DateFormat('HH:mm:ss').format(provider.currentData!.waktu)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemperatureCard(SensorData data) {
    final isNormal = data.isSuhuNormal;

    return Card(
      color: isNormal ? Colors.blue[50] : Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '🌡️ Suhu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (!isNormal)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'ABNORMAL',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${data.suhu.toStringAsFixed(1)}°C',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: isNormal ? Colors.blue : Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Rentang normal: -5°C hingga 5°C',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoorStatusCard(SensorData data, SensorProvider provider) {
    final isTerbuka = data.isPintuTerbuka;

    return Card(
      color: isTerbuka ? Colors.red[50] : Colors.green[50],
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '🚪 Status Pintu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isTerbuka ? Colors.red : Colors.green,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    data.pintu.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Icon(
              isTerbuka
                  ? Icons.door_front_door
                  : Icons.door_front_door_outlined,
              size: 80,
              color: isTerbuka ? Colors.red : Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuzzerStatusCard(SensorData data) {
    final isBuzzerOn = data.isBuzzerOn;

    return Card(
      color: isBuzzerOn ? Colors.yellow[50] : Colors.grey[50],
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              isBuzzerOn ? Icons.notifications_active : Icons.notifications_off,
              size: 40,
              color: isBuzzerOn ? Colors.orange : Colors.grey,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🔔 Status Buzzer',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isBuzzerOn ? 'Alarm Menyala' : 'Tidak Aktif',
                    style: TextStyle(
                      fontSize: 16,
                      color: isBuzzerOn ? Colors.orange : Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel(SensorProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🎮 Kontrol Pintu',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: provider.isConnected ? provider.closeDoor : null,
                    icon: const Icon(Icons.published_with_changes),
                    label: const Text('Tutup Paksa / Reset Servo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
