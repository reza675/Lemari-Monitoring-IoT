# Konfigurasi Tambahan

## Untuk iOS (jika deploy ke iPhone/iPad)

### 1. Edit Info.plist
File: `ios/Runner/Info.plist`

Tambahkan sebelum `</dict>`:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>
```

### 2. Xcode Configuration
1. Buka `ios/Runner.xcworkspace` di Xcode
2. Pilih Runner → Signing & Capabilities
3. Enable: "Background Modes" → "Background fetch"
4. Enable: "Push Notifications"

## Android API Level

Minimum SDK: 21 (Android 5.0)
Target SDK: 34 (Android 14)

File: `android/app/build.gradle.kts`

## Permissions yang Sudah Dikonfigurasi

### Android (AndroidManifest.xml)
✅ INTERNET - Koneksi ke middleware
✅ ACCESS_NETWORK_STATE - Cek status jaringan  
✅ POST_NOTIFICATIONS - Kirim notifikasi (Android 13+)
✅ VIBRATE - Getaran saat notifikasi
✅ RECEIVE_BOOT_COMPLETED - Auto-start setelah reboot
✅ usesCleartextTraffic - Allow HTTP (non-HTTPS)

## Build Commands

### Debug APK (Testing)
```bash
flutter build apk --debug
```

### Release APK (Production)
```bash
flutter build apk --release
```
APK location: `build/app/outputs/flutter-apk/app-release.apk`

### App Bundle (Google Play Store)
```bash
flutter build appbundle --release
```

### iOS (macOS only)
```bash
flutter build ios --release
```

## Environment Setup

### Flutter Doctor
```bash
flutter doctor -v
```

Pastikan semua ✓ (checkmark) kecuali yang tidak digunakan.

### Required:
- ✓ Flutter SDK
- ✓ Android toolchain
- ✓ Android Studio / VS Code
- ✓ Connected device (emulator/physical)

### Optional:
- iOS toolchain (hanya di macOS)
- Xcode (hanya di macOS)

## Testing Devices

### Android Emulator
```bash
flutter emulators
flutter emulators --launch <emulator_id>
flutter run
```

### Physical Device
1. Enable Developer Options
2. Enable USB Debugging
3. Connect via USB
4. Run: `flutter devices`
5. Run: `flutter run`

### Chrome (Web Testing)
```bash
flutter run -d chrome --web-port=8080
```

## Hot Reload

Saat development, gunakan hot reload untuk perubahan cepat:
- Press `r` in terminal → Hot reload
- Press `R` in terminal → Hot restart
- Press `q` → Quit

## Debugging

### View Logs
```bash
flutter logs
```

### Android Logcat
```bash
adb logcat | grep flutter
```

### Clear Cache
```bash
flutter clean
flutter pub get
```

## Performance Tips

1. **Release Mode**: Selalu test performance di release mode
2. **Profiling**: Use DevTools untuk profiling
```bash
flutter pub global activate devtools
flutter pub global run devtools
```

3. **Build Size**: Optimize APK size
```bash
flutter build apk --split-per-abi
```

## Known Issues & Solutions

### Issue: WebSocket not connecting on Android physical device
**Solution:** 
- Use IP address instead of localhost
- Ensure phone and PC on same WiFi network
- Check firewall settings

### Issue: Notifications not showing
**Solution:**
- Check app permissions in phone settings
- For Android 13+, request POST_NOTIFICATIONS permission
- Reinstall app if needed

### Issue: "Waiting for another flutter command to release the startup lock"
**Solution:**
```bash
taskkill /F /IM dart.exe
# atau restart komputer
```

## App Size Optimization

### Analyze Size
```bash
flutter build apk --analyze-size
```

### Remove Unused Resources
Edit `pubspec.yaml`:
```yaml
flutter:
  uses-material-design: true
  # Only include needed assets
  assets:
    - assets/images/icon.png
```

## CI/CD Setup (Optional)

### GitHub Actions
Create `.github/workflows/flutter.yml`:
```yaml
name: Flutter CI
on: [push, pull_request]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.9.2'
      - run: flutter pub get
      - run: flutter test
      - run: flutter build apk --release
```

---

## Quick Reference

| Command | Description |
|---------|-------------|
| `flutter pub get` | Install dependencies |
| `flutter run` | Run app (debug) |
| `flutter build apk` | Build APK |
| `flutter clean` | Clean build cache |
| `flutter doctor` | Check environment |
| `flutter devices` | List connected devices |
| `flutter logs` | View app logs |

---

**Happy Coding! 🚀**
