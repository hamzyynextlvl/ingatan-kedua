import 'app_settings.dart';
import 'backup_service.dart';
import 'note_db.dart';
import 'notification_service.dart';

/// Dipanggil setiap catatan berubah: jadwalkan ulang notifikasi pengingat.
Future<void> syncAfterChange() async {
  try {
    await syncReminders();
  } catch (_) {
    // Notifikasi gagal dijadwalkan tidak boleh menggagalkan penyimpanan.
  }
}

Future<void> syncReminders() async {
  final s = AppSettings.instance;
  final notes = await NoteDb.instance.all();
  await NotificationService.instance
      .rescheduleAll(notes, enabled: s.notifOn, hour: s.notifHour);
}

/// Cadangan otomatis: paling sering sekali sehari, dijalankan diam-diam
/// saat aplikasi dibuka. Tidak meminta login ulang (silent sign-in).
Future<void> maybeAutoBackup() async {
  final s = AppSettings.instance;
  if (!s.backupOn || !s.autoBackup) return;
  final last = s.lastBackupAt;
  if (last != null && DateTime.now().difference(last).inHours < 24) return;
  try {
    await BackupService.instance.backupNow(interactive: false);
  } catch (_) {
    // Coba lagi lain kali.
  }
}
