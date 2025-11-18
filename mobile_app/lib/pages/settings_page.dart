import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _ipController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedIp();
  }

  // Ambil IP yang tersimpan saat halaman dibuka
  Future<void> _loadSavedIp() async {
    final prefs = await SharedPreferences.getInstance();
    // Default IP
    String savedIp = prefs.getString('server_ip') ?? '192.168.1.5'; 
    
    setState(() {
      _ipController.text = savedIp;
      _isLoading = false;
    });
  }

  // Simpan IP baru ke memori HP
  Future<void> _saveIp() async {
    if (_ipController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('IP Address tidak boleh kosong!')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_ip', _ipController.text.trim());
    
    if (!mounted) return;

    // Beri info ke user dan kembali
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('IP Tersimpan! Silakan RESTART aplikasi.')),
    );
    Navigator.pop(context, true); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pengaturan Server")),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Konfigurasi IP Middleware",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text("Masukkan IP Laptop/Server Anda (tanpa http/ws):"),
                const SizedBox(height: 16),
                TextField(
                  controller: _ipController,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'IP Address',
                    hintText: 'Contoh: 192.168.1.8',
                    prefixIcon: Icon(Icons.wifi),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _saveIp,
                  icon: const Icon(Icons.save),
                  label: const Text("Simpan & Terapkan"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
    );
  }
}