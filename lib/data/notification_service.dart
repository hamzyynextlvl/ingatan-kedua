import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/category.dart';
import '../models/note.dart';
import 'reminders.dart';

/// Notifikasi lokal untuk pengingat catatan. Tidak butuh internet atau server.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat',
      'Pengingat catatan',
      channelDescription: 'Pengingat dokumen, garansi, dan kegiatan berulang',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));
    _ready = true;
  }

  Future<void> requestPermission() async {
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> showNow(String title, String body) async {
    await init();
    await _plugin.show(999999, title, body, _details);
  }

  /// Hapus semua jadwal lalu buat ulang dari daftar catatan.
  /// Dipanggil setiap catatan berubah atau pengaturan notifikasi berubah.
  Future<void> rescheduleAll(List<Note> notes,
      {required bool enabled, required int hour}) async {
    await init();
    await _plugin.cancelAll();
    if (!enabled) return;

    final now = tz.TZDateTime.now(tz.local);
    for (final n in notes) {
      final info = remindInfo(n);
      if (info == null || n.id == null) continue;

      final day = today().add(Duration(days: max(0, info.notifyIn)));
      var when = tz.TZDateTime(tz.local, day.year, day.month, day.day, hour);
      if (!when.isAfter(now)) {
        // Sudah masuk masa pengingat: ingatkan di jam berikutnya yang tersedia.
        when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);
        if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
      }

      final cat = categoryByKey(n.category);
      final body = cat.isSecret
          ? 'Buka Ingatan Kedua untuk melihat catatan.'
          : (n.content.isEmpty ? 'Buka Ingatan Kedua untuk melihat catatan.' : n.content);

      await _plugin.zonedSchedule(
        n.id!,
        notificationTitle(n, info),
        body,
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
