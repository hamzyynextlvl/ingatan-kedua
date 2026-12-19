import '../models/note.dart';

/// Konfigurasi pengingat per kategori (Versi 2).
class RemindConfig {
  /// true = ingatkan N hari SEBELUM tanggal habis.
  /// false = ingatkan untuk mengulang TIAP N hari sejak terakhir dilakukan.
  final bool before;
  final String label;
  final int defaultDays;
  final List<(int, String)> options;

  const RemindConfig({
    required this.before,
    required this.label,
    required this.defaultDays,
    required this.options,
  });
}

const remindConfigs = <String, RemindConfig>{
  'dokumen': RemindConfig(
    before: true,
    label: 'Ingatkan sebelum habis',
    defaultDays: 7,
    options: [(1, '1 hari'), (7, '7 hari'), (30, '30 hari')],
  ),
  'garansi': RemindConfig(
    before: true,
    label: 'Ingatkan sebelum garansi habis',
    defaultDays: 30,
    options: [(7, '7 hari'), (30, '30 hari'), (60, '60 hari')],
  ),
  'terakhir': RemindConfig(
    before: false,
    label: 'Ingatkan untuk mengulang tiap',
    defaultDays: 90,
    options: [(30, '1 bulan'), (90, '3 bulan'), (180, '6 bulan')],
  ),
};

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

int _daysBetween(DateTime from, DateTime to) =>
    DateTime(to.year, to.month, to.day)
        .difference(DateTime(from.year, from.month, from.day))
        .inDays;

class RemindInfo {
  final bool before;

  /// Hari sampai jatuh tempo (negatif = sudah lewat).
  final int dueIn;

  /// Hari sampai notifikasi pertama (<= 0 = sudah masuk masa pengingat).
  final int notifyIn;

  const RemindInfo(this.before, this.dueIn, this.notifyIn);
}

RemindInfo? remindInfo(Note n) {
  final cfg = remindConfigs[n.category];
  if (cfg == null || n.remindDays == null) return null;
  if (cfg.before) {
    if (n.dueAt == null) return null;
    final dueIn = _daysBetween(today(), n.dueAt!);
    return RemindInfo(true, dueIn, dueIn - n.remindDays!);
  }
  final since = n.lastDoneAt == null ? 0 : _daysBetween(n.lastDoneAt!, today());
  final dueIn = n.remindDays! - since;
  return RemindInfo(false, dueIn, dueIn);
}

/// Masuk bagian "Segera" di beranda?
bool isSoon(RemindInfo r) => r.before ? r.dueIn <= 30 : r.dueIn <= 7;

String intervalLabel(int days) => switch (days) {
      30 => '1 bulan',
      90 => '3 bulan',
      180 => '6 bulan',
      _ => '$days hari',
    };

/// Teks status di bagian "Segera".
String soonLabel(Note n, RemindInfo r) {
  final late = r.dueIn < 0;
  if (!r.before) {
    if (late) return 'Sudah waktunya · lewat ${-r.dueIn} hari';
    if (r.dueIn == 0) return 'Waktunya hari ini';
    return 'Jadwal ulang ${r.dueIn} hari lagi';
  }
  final prefix = n.category == 'garansi' ? 'Garansi ' : '';
  final s = late
      ? 'lewat ${-r.dueIn} hari'
      : (r.dueIn == 0 ? 'habis hari ini' : 'habis ${r.dueIn} hari lagi');
  final text = prefix + s;
  return text[0].toUpperCase() + text.substring(1);
}

/// Judul notifikasi HP.
String notificationTitle(Note n, RemindInfo r) {
  if (!r.before) return 'Waktunya ${n.title.toLowerCase()} lagi';
  return '${n.title} · ${soonLabel(n, r).toLowerCase()}';
}
