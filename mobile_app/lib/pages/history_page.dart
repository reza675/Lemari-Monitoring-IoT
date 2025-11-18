import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/sensor_provider.dart';
import '../models/sensor_data.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Data'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Consumer<SensorProvider>(
        builder: (context, provider, _) {
          if (provider.history.isEmpty) {
            return const Center(child: Text('Belum ada data riwayat'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chart Suhu
                _buildTemperatureChart(provider.history),
                const SizedBox(height: 24),

                // List History
                const Text(
                  'Log Historis',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...provider.history
                    .take(50)
                    .map((data) => _buildHistoryItem(data)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTemperatureChart(List<SensorData> history) {
    final recentData = history.take(20).toList().reversed.toList();
    if (history.isEmpty) return const SizedBox();

    // Auto-calculate min and max Y values with padding
    final temps = recentData.map((e) => e.suhu).toList();
    final minTemp = temps.reduce((a, b) => a < b ? a : b);
    final maxTemp = temps.reduce((a, b) => a > b ? a : b);
    final padding = (maxTemp - minTemp) * 0.2; // 20% padding
    final minY = minTemp - padding - 1;
    final maxY = maxTemp + padding + 1;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📊 Grafik Suhu (20 Data Terakhir)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: (maxY - minY) / 5, // Interval grid H
                    verticalInterval: (recentData.length > 5)
                        ? (recentData.length / 5).floorToDouble()
                        : 1, // Interval grid V
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.withOpacity(0.2),
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: Colors.grey.withOpacity(0.2),
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44, // Beri ruang lebih untuk label
                        getTitlesWidget: (value, meta) {
                          // Hanya tampilkan label jika itu bukan batas atas/bawah
                          if (value == meta.max || value == meta.min) {
                            return const SizedBox();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(right: 4.0),
                            child: Text(
                              '${value.toInt()}°C',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32, // Ruang untuk label bawah
                        interval: (recentData.length / 4)
                            .ceilToDouble(), // Tampilkan ~4 label waktu
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < recentData.length) {
                            final time = DateFormat(
                              'HH:mm',
                            ).format(recentData[value.toInt()].waktu);
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                time,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey.withOpacity(0.3)),
                  ),

                  minY: minY.floorToDouble(),
                  maxY: maxY.ceilToDouble(),
                  // ------------------------------
                  lineBarsData: [
                    LineChartBarData(
                      spots: recentData.asMap().entries.map((entry) {
                        return FlSpot(entry.key.toDouble(), entry.value.suhu);
                      }).toList(),
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.blue.withOpacity(0.1),
                      ),
                    ),
                  ],
                  // Tambahkan data batas normal
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: 5, // Batas atas normal
                        color: Colors.green.withOpacity(0.5),
                        strokeWidth: 2,
                        dashArray: [5, 5],
                      ),
                      HorizontalLine(
                        y: -5, // Batas bawah normal
                        color: Colors.green.withOpacity(0.5),
                        strokeWidth: 2,
                        dashArray: [5, 5],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Tambahkan legenda
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 10, height: 10, color: Colors.blue),
                const SizedBox(width: 4),
                const Text('Suhu', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 16),
                Container(
                  width: 10,
                  height: 2,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.5),
                    border: Border.all(color: Colors.green.withOpacity(0.5)),
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'Batas Normal (-5°C s/d 5°C)',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(SensorData data) {
    final isNormal = data.isSuhuNormal;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: !isNormal
              ? Colors.orange.withOpacity(0.5)
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isNormal
              ? Colors.blue.withOpacity(0.1)
              : Colors.orange.withOpacity(0.1),
          child: Icon(
            isNormal ? Icons.thermostat_auto : Icons.warning_amber_rounded,
            color: isNormal ? Colors.blue : Colors.orange,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Text(
              '${data.suhu.toStringAsFixed(1)}°C',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isNormal ? Colors.black : Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              data.isPintuTerbuka
                  ? Icons.door_front_door
                  : Icons.door_front_door_outlined,
              size: 18,
              color: data.isPintuTerbuka ? Colors.red : Colors.green,
            ),
            const SizedBox(width: 4),
            Text(
              data.pintu,
              style: TextStyle(
                fontSize: 12,
                color: data.isPintuTerbuka ? Colors.red : Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            if (data.isBuzzerOn)
              const Icon(
                Icons.notifications_active,
                size: 18,
                color: Colors.orange,
              ),
          ],
        ),
        subtitle: Text(
          DateFormat('dd MMM yyyy, HH:mm:ss').format(data.waktu),
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ),
    );
  }
}
