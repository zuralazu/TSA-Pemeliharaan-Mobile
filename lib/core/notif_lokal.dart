import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifikasi HP lokal (tanpa Firebase): muncul selama aplikasi masih hidup,
/// di depan maupun di latar belakang.
class NotifLokal {
  NotifLokal._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _siap = false;

  /// Dipanggil saat notifikasi diketuk, dengan payload-nya.
  static ValueChanged<String?>? onDiketuk;

  static Future<void> siapkan() async {
    if (_siap || kIsWeb) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (r) => onDiketuk?.call(r.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _siap = true;
  }

  static Future<void> tampilkan({required int id, required String judul, required String isi, String? payload}) async {
    if (!_siap) return;
    await _plugin.show(
      id: id,
      title: judul,
      body: isi,
      payload: payload,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'laporan_inspeksi',
          'Laporan inspeksi',
          channelDescription: 'Laporan inspeksi baru yang menunggu validasi',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
