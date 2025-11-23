# Cara Menjalankan Sistem Lengkap

## ⚠️ PENTING: Atasi Masalah Koneksi

**Jika mobile app tidak bisa terhubung ke server, baca file:**
📄 **[TROUBLESHOOTING_KONEKSI.md](TROUBLESHOOTING_KONEKSI.md)**

**Langkah Cepat:**
1. Jalankan `middleware/allow-firewall.bat` **as Administrator** untuk membuka port 3000
2. Pastikan HP dan komputer dalam WiFi yang sama
3. Update IP di Settings mobile app sesuai IP komputer Anda

---

## Persiapan

### 1. Cek IP Address Komputer Anda
**Windows:**
```powershell
ipconfig
```
Lihat di "IPv4 Address" bagian WiFi, misalnya: `10.150.254.187`

**Linux/Mac:**
```bash
ifconfig
# atau
ip addr
```

### 2. Buka Windows Firewall untuk Port 3000 (WAJIB!)
**Cara Mudah:**
1. Klik kanan `middleware/allow-firewall.bat`
2. Pilih **"Run as administrator"**

**Cara Manual:** Lihat [TROUBLESHOOTING_KONEKSI.md](TROUBLESHOOTING_KONEKSI.md)

### 3. Update IP di Mobile App
**TIDAK PERLU edit kode!** Cukup:
1. Buka aplikasi mobile
2. Pergi ke halaman **Settings**
3. Masukkan IP komputer (contoh: `10.150.254.187`)
4. Klik "Simpan"
5. **Restart aplikasi**

## Langkah Menjalankan

### Step 1: Jalankan Middleware
```bash
cd middleware
node index.js
```
✅ Tunggu hingga muncul:
- `[OK] Server Web & API berjalan di http://0.0.0.0:3000`
- `[OK] Dapat diakses dari IP lokal: http://10.150.254.187:3000`
- `[OK] Terhubung ke Broker MQTT`

### Step 2: Jalankan ESP32 (Wokwi Simulator)
1. Buka Wokwi atau PlatformIO
2. Upload code ke ESP32
3. Monitor serial untuk memastikan:
   - WiFi terhubung
   - MQTT connected

### Step 3: Jalankan Mobile App

**Install dependencies (hanya pertama kali):**
```bash
cd mobile_app
flutter pub get
```

**Jalankan aplikasi:**

**Untuk Android:**
```bash
flutter run
```

**Untuk Web (testing):**
```bash
flutter run -d chrome
```

**Untuk Android Device (via USB Debugging):**
1. Enable USB Debugging di HP Android
2. Hubungkan ke komputer via USB
3. Jalankan `flutter run`

## Testing Sistem

### Test 1: Koneksi Real-Time
1. Buka mobile app
2. Lihat kartu status → harus hijau "Terhubung"
3. Data suhu harus update otomatis

### Test 2: Kontrol Pintu
1. Klik "Buka Pintu" di mobile app
2. Lihat di serial monitor ESP32 → Servo bergerak ke 90°
3. Klik "Tutup Pintu"
4. Servo kembali ke 0°

### Test 3: Notifikasi Suhu
1. Ubah suhu di simulator hingga > 5°C atau < -5°C
2. Notifikasi "Peringatan Suhu" muncul di mobile app

### Test 4: Notifikasi Pintu
1. Buka pintu via mobile app
2. Tunggu > 30 detik
3. Notifikasi "Pintu terbuka terlalu lama" muncul

### Test 5: Grafik & History
1. Klik icon history (⏱️) di app bar
2. Lihat grafik suhu 20 data terakhir
3. Scroll log historis

## Troubleshooting

### ❌ Mobile app tidak bisa connect
**Solusi:**
- Pastikan HP dan komputer di WiFi yang sama
- Cek IP address di `main.dart` sudah benar
- Restart middleware
- Disable firewall sementara untuk testing

### ❌ ESP32 tidak kirim data
**Solusi:**
- Cek serial monitor untuk error
- Pastikan MQTT broker (`broker.emqx.io`) bisa diakses
- Reset ESP32

### ❌ Notifikasi tidak muncul
**Solusi:**
- Cek permission notifikasi di Settings HP
- Restart aplikasi
- Clear app data dan reinstall

### ❌ Data tidak realtime
**Solusi:**
- Pull down untuk refresh
- Klik icon cloud untuk reconnect
- Restart middleware

## Arsitektur Sistem

```
[ESP32] 
   ↓ MQTT (broker.emqx.io)
   ↓
[Middleware Server]
   ↓ WebSocket
   ↓
[Mobile App (Flutter)]
   ↓
[User]
```

### Port yang digunakan:
- **MQTT Broker**: `broker.emqx.io:1883`
- **Middleware**: `localhost:3000` (WebSocket & HTTP)
- **Database**: PostgreSQL (Neon cloud)

## Fitur Sesuai Ketentuan

✅ **Layer 4 - Application Layer:**
1. ✅ Mobile App menampilkan data real-time
2. ✅ Notifikasi peringatan otomatis
3. ✅ Dashboard monitoring dengan grafik
4. ✅ Akses via internet (WebSocket)

## Demo Scenario

### Skenario 1: Normal Operation
- Suhu: 0°C (normal)
- Pintu: Tertutup
- Buzzer: OFF
- App: Status hijau, no alert

### Skenario 2: Suhu Abnormal
- Suhu: 8°C (abnormal)
- App: Kartu suhu oranye + notifikasi
- Buzzer: OFF (belum 30 detik)

### Skenario 3: Pintu Terbuka Lama
- Buka pintu via app
- Tunggu >30 detik
- App: Notifikasi "Pintu terbuka terlalu lama"
- Buzzer: ON (alarm)

### Skenario 4: Auto-Close
- Pintu terbuka >40 detik
- ESP32 otomatis tutup servo
- App: Status pintu update → Tertutup

## Production Checklist

Sebelum deploy production:
- [ ] Ganti MQTT broker jika perlu (private broker)
- [ ] Setup SSL/TLS untuk WebSocket (wss://)
- [ ] Konfigurasi authentication
- [ ] Build release APK: `flutter build apk --release`
- [ ] Test di berbagai device Android
- [ ] Setup analytics & crash reporting
- [ ] Backup database secara berkala

---

**Dibuat untuk memenuhi ketentuan Application Layer (Layer 4) - IoT Project**
