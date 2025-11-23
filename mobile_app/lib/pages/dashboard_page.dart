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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
            ),
          ),
        ),
        title: Column(
          children: [
            const Text(
              'Smart Fridge Monitor',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Real-time System',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.w300,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          // Tombol History
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: "Riwayat Data",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryPage()),
              );
            },
          ),
          // Tombol Settings
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: "Konfigurasi IP",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ).then((value) {
                // Jika user menyimpan settingan baru (value == true)
                if (value == true) {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      shape: RoundedRectangleBorder(  
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: const Row(
                        children: [
                          Icon(Icons.check_circle, color: Color(0xFF43A047)),
                          SizedBox(width: 12),
                          Text("Tersimpan"),
                        ],
                      ),
                      content: const Text(
                        "IP baru telah disimpan.\n\nSilakan tekan tombol 'Hubungkan' atau Restart aplikasi jika perlu.",
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text(
                            "OK",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              });
            },
          ),
        ],
      ),
      body: Consumer<SensorProvider>(
        builder: (context, provider, _) {
          // --- LOGIKA BARU DI SINI ---
          // Jika data belum ada (aplikasi baru buka / belum konek)
          if (provider.currentData == null) {
            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 30,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.cloud_off_rounded,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                        ),
                        const SizedBox(height: 32),
                        const Text(
                          'Tidak Ada Koneksi',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Pastikan server sudah berjalan dan\nIP Address sudah dikonfigurasi dengan benar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 40),
                        ElevatedButton.icon(
                          onPressed: () {
                            provider.reconnect();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Mencoba menghubungkan...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),

                                backgroundColor: Colors.white,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 24),
                          label: const Text(
                            'COBA LAGI',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF2196F3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 48,
                              vertical: 16,
                            ),
                            elevation: 5,
                          ),
                        ),

                        // Tampilkan error jika ada (misal koneksi gagal)
                        if (provider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 24.0),
                            child: Text(
                              'Error: ${provider.errorMessage}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          // Jika Data ADA, tampilkan Dashboard seperti biasa
          final data = provider.currentData!;

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
              ),
            ),
            child: RefreshIndicator(
              onRefresh: () async {
                provider.reconnect();
                await Future.delayed(const Duration(seconds: 1));
              },
              color: const Color(0xFF2196F3),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 100,
                          left: 12,
                          right: 12,
                          bottom: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildStatusCard(provider),
                            const SizedBox(height: 16),
                            _buildTemperatureCard(data),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDoorStatusCard(data, provider),
                                ),
                                const SizedBox(width: 16),
                                Expanded(child: _buildBuzzerStatusCard(data)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildControlPanel(provider),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  // --- Widget-widget kecil di bawah ini sama persis seperti sebelumnya ---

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
                      'Terakhir update: ${DateFormat('HH:mm:ss').format(provider.currentData!.waktu.toLocal())}',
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
    // --- LOGIKA WARNA BARU ---
    Color tempColor;
    Color bgLightColor;
    Color bgDarkColor;
    String statusText;
    IconData statusIcon;

    if (data.isSuhuBahaya) {
      // KONDISI >= 35 Derajat
      tempColor = const Color(0xFFE53935); 
      bgLightColor = Colors.red.shade50;
      bgDarkColor = Colors.red.shade100;
      statusText = 'BAHAYA';
      statusIcon = Icons.fire_truck;
    } else if (!data.isSuhuNormal) {
      // KONDISI > 5 atau < -5 tapi
      tempColor = const Color(0xFFFF9800);
      bgLightColor = Colors.orange.shade50;
      bgDarkColor = Colors.orange.shade100;
      statusText = 'WARNING';
      statusIcon = Icons.warning_rounded;
    } else {
      // KONDISI NORMAL
      tempColor = const Color(0xFF2196F3);
      bgLightColor = Colors.blue.shade50;
      bgDarkColor = Colors.blue.shade100;
      statusText = 'NORMAL';
      statusIcon = Icons.check_circle_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, bgLightColor],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tempColor.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tempColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.thermostat_rounded,
                        color: tempColor,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'Suhu',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF263238),
                      ),
                    ),
                  ],
                ),
                // Badge Status
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tempColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: tempColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        statusIcon,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '${data.suhu.toStringAsFixed(1)}°',
              style: TextStyle(
                fontSize: 68,
                fontWeight: FontWeight.bold,
                color: tempColor,
                height: 1,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(height: 10),
            // Info Text Bawah
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: bgDarkColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Colors.grey.shade800,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    data.isSuhuBahaya 
                        ? 'Suhu Kritis! Buzzer Aktif.' 
                        : 'Normal: -5°C hingga 5°C',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.w600,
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

  Widget _buildDoorStatusCard(SensorData data, SensorProvider provider) {
    final isTerbuka = data.isPintuTerbuka;
    final doorColor = isTerbuka
        ? const Color(0xFFE53935)
        : const Color(0xFF43A047);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: doorColor.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isTerbuka
                      ? [const Color(0xFFE53935), const Color(0xFFD32F2F)]
                      : [const Color(0xFF43A047), const Color(0xFF388E3C)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: doorColor.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                isTerbuka
                    ? Icons.door_front_door_rounded
                    : Icons.door_front_door_outlined,
                size: 36,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '🚪 Pintu',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              data.pintu.toUpperCase(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: doorColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuzzerStatusCard(SensorData data) {
    final isBuzzerOn = data.isBuzzerOn;
    final buzzerColor = isBuzzerOn
        ? const Color(0xFFFF9800)
        : Colors.grey.shade400;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: buzzerColor.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isBuzzerOn
                      ? [const Color(0xFFFF9800), const Color(0xFFF57C00)]
                      : [Colors.grey.shade300, Colors.grey.shade400],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: buzzerColor.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                isBuzzerOn
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_rounded,
                size: 36,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '🔔 Buzzer',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isBuzzerOn ? 'AKTIF' : 'NON-AKTIF',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: buzzerColor,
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
                    // controlDoor dengan parameter 'BUKA'
                    onPressed: provider.isConnected 
                        ? () => provider.controlDoor('BUKA') 
                        : null,
                    icon: const Icon(Icons.lock_open_rounded),
                    label: const Text('Buka'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green, 
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    // controlDoor dengan parameter 'TUTUP'
                    onPressed: provider.isConnected 
                        ? () => provider.controlDoor('TUTUP') 
                        : null,
                    icon: const Icon(Icons.lock_outline_rounded),
                    label: const Text('Tutup'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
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
