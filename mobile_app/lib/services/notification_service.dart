import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);
    _isInitialized = true;
    print('[Notification] Service initialized');
  }

  Future<void> showNotification({
    required String title,
    required String body,
    NotificationPriority priority = NotificationPriority.high,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    const androidDetails = AndroidNotificationDetails(
      'lemari_monitoring',
      'Lemari Monitoring',
      channelDescription: 'Notifikasi untuk monitoring lemari pendingin',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      details,
    );

    print('[Notification] Shown: $title - $body');
  }

  Future<void> showSuhuAlert(double suhu) async {
    await showNotification(
      title: '⚠️ Peringatan Suhu!',
      body: 'Suhu lemari $suhu°C melewati batas normal (-5°C hingga 5°C)',
      priority: NotificationPriority.high,
    );
  }

  Future<void> showPintuAlert() async {
    await showNotification(
      title: '🚪 Peringatan Pintu!',
      body: 'Pintu lemari terbuka terlalu lama! Tutup segera.',
      priority: NotificationPriority.high,
    );
  }

  Future<void> showCriticalAlert(double suhu) async {
    await showNotification(
      title: 'HERMES ALARM: SUHU KRITIS! 🔥',
      body: 'Suhu mencapai $suhu°C. Buzzer dinyalakan otomatis. Segera periksa!',
      priority: NotificationPriority.high,
    );
  }
}

enum NotificationPriority { low, medium, high }
