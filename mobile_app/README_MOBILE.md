# Mobile App - Lemari Monitoring

Aplikasi mobile untuk monitoring lemari pendingin secara real-time dengan notifikasi otomatis.

## Fitur Utama (Sesuai Ketentuan Layer 4 - Application Layer)

### 1. Mobile App (Android / iOS)
- Menampilkan data suhu dan status pintu secara real-time
- Menerima notifikasi dari Middleware
- Dashboard monitoring dengan tampilan yang mudah dipahami
- Kontrol pintu jarak jauh (buka/tutup)

### 2. Notifikasi Peringatan
- **Peringatan Suhu**: Otomatis muncul jika suhu melebihi batas normal (-5°C hingga 5°C)
- **Peringatan Pintu**: Otomatis muncul jika pintu terbuka terlalu lama (>30 detik)
- Cooldown 2 menit untuk mencegah spam notifikasi

### 3. Dashboard Monitoring
- Menampilkan riwayat data suhu dan status pintu
- Grafik visualisasi suhu (20 data terakhir)
- Log historis hingga 100 data terakhir
- Tampilan kartu untuk setiap status (Suhu, Pintu, Buzzer)

### 4. Akses Internet
- Koneksi real-time via WebSocket ke Middleware
- Auto-reconnect jika koneksi terputus
- Indikator status koneksi

## Cara Instalasi

### 1. Install Dependencies
```bash
cd mobile_app
flutter pub get
```

### 2. Konfigurasi URL Middleware
Edit file `lib/main.dart`, ganti `localhost` dengan IP address komputer yang menjalankan middleware:

```dart
const String middlewareUrl = 'ws://192.168.1.100:3000';
```

**Cara mendapatkan IP Address:**
- Windows: Buka CMD, ketik `ipconfig`, lihat di "IPv4 Address"
- Linux/Mac: Buka Terminal, ketik `ifconfig` atau `ip addr`

### 3. Pastikan Middleware Berjalan
```bash
cd middleware
node index.js
```

### 4. Jalankan Aplikasi Mobile

**Untuk Android (Emulator atau Device):**
```bash
flutter run
```

**Untuk Web (Testing):**
```bash
flutter run -d chrome
```

## Struktur Aplikasi

```
mobile_app/
├── lib/
│   ├── main.dart                          # Entry point aplikasi
│   ├── models/
│   │   └── sensor_data.dart               # Model data sensor
│   ├── services/
│   │   ├── websocket_service.dart         # Service WebSocket real-time
│   │   └── notification_service.dart      # Service notifikasi lokal
│   ├── providers/
│   │   └── sensor_provider.dart           # State management
│   └── pages/
│       ├── dashboard_page.dart            # Halaman dashboard utama
│       └── history_page.dart              # Halaman riwayat data
```

## Troubleshooting

### Aplikasi tidak terhubung ke middleware
1. Pastikan middleware berjalan (`node index.js`)
2. Cek IP address sudah benar di `main.dart`
3. Pastikan HP dan komputer di jaringan yang sama (WiFi yang sama)
4. Cek firewall tidak memblokir port 3000

### Notifikasi tidak muncul
1. Cek permission notifikasi di Settings HP
2. Pastikan aplikasi tidak di-force stop
3. Restart aplikasi

### Data tidak update
1. Refresh halaman (pull down)
2. Klik icon cloud untuk reconnect
3. Cek koneksi internet

## Dependencies

- `flutter`: SDK Flutter
- `provider`: State management
- `web_socket_channel`: WebSocket real-time
- `http`: REST API calls
- `fl_chart`: Grafik visualisasi
- `flutter_local_notifications`: Notifikasi lokal
- `intl`: Format tanggal/waktu
- `shared_preferences`: Storage lokal
