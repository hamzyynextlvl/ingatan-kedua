import 'package:flutter/material.dart';

import '../data/app_settings.dart';
import '../data/backup_service.dart';
import '../data/note_db.dart';
import '../data/notification_service.dart';
import '../data/reminders.dart';
import '../data/sync.dart';
import '../theme/glass.dart';
import '../widgets/category_icon.dart';
import '../widgets/profile_avatar.dart';
import 'lock_screen.dart';
import 'profile_screen.dart';

/// Pengaturan: profil, cadangan, keamanan, notifikasi.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.openBackupSetup = false});

  /// Langsung buka form "Aktifkan cadangan" (dari kartu di beranda).
  final bool openBackupSetup;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final s = AppSettings.instance;
  final _backup = BackupService.instance;
  final _pass = TextEditingController();

  late bool _setupOpen = widget.openBackupSetup;
  String? _passError;
  bool _busy = false;
  int _remindCount = 0;

  @override
  void initState() {
    super.initState();
    s.addListener(_changed);
    _countReminders();
  }

  @override
  void dispose() {
    s.removeListener(_changed);
    _pass.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _countReminders() async {
    final notes = await NoteDb.instance.all();
    if (mounted) setState(() => _remindCount = notes.where((n) => remindInfo(n) != null).length);
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } on BackupException catch (e) {
      _toast(e.message);
    } catch (e) {
      debugPrint('Pengaturan gagal: $e');
      final t = e.toString().replaceAll('\n', ' ');
      _toast('Ada kendala, coba lagi nanti. (${t.length > 80 ? t.substring(0, 80) : t})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enableBackup() async {
    if (_pass.text.length < 8) {
      setState(() => _passError = 'Sandi minimal 8 karakter');
      return;
    }
    await _run(() async {
      await _backup.setPassword(_pass.text);
      final count = await _backup.backupNow();
      await s.setBackupOn(true);
      _pass.clear();
      setState(() => _setupOpen = false);
      _toast('Cadangan aktif · $count catatan tersimpan');
    });
  }

  Future<void> _restore() async {
    final ctrl = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan dari cadangan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Catatan di HP ini akan diganti dengan isi cadangan.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Sandi cadangan'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (password == null || password.isEmpty) return;
    await _run(() async {
      final count = await _backup.restore(password);
      _toast('$count catatan dipulihkan');
      _countReminders();
    });
  }

  String get _backupStatus {
    if (!s.backupOn) return 'Belum aktif';
    final d = s.lastBackupAt;
    if (d == null) return 'Aktif';
    final diff = DateTime.now().difference(d);
    final when = diff.inMinutes < 1
        ? 'baru saja'
        : diff.inHours < 1
            ? '${diff.inMinutes} menit lalu'
            : diff.inDays < 1
                ? '${diff.inHours} jam lalu'
                : '${d.day}/${d.month}/${d.year}';
    return 'Aktif · terakhir $when';
  }

  Future<void> _changePin() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => LockScreen(
        mode: LockMode.create,
        onDone: () {
          Navigator.of(ctx).pop();
          _toast('PIN baru tersimpan');
        },
      ),
    ));
  }

  Future<void> _testNotif() async {
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.showNow(
        'Pengingat aktif', 'Kamu akan diingatkan jam ${s.notifHourLabel}.');
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      title: 'Pengaturan',
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const SectionLabel('Profil'),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Row(
                children: [
                  ProfileAvatar(nickname: s.nickname, color: s.avatarColor, photoPath: s.avatarPath),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.nickname.isEmpty ? 'Nama panggilan belum diisi' : s.nickname,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text('Edit profil', style: TextStyle(fontSize: 13, color: Glass.white(0.78))),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Glass.white(0.6)),
                ],
              ),
            ),

            const SectionLabel('Cadangan'),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const DuotoneTile(
                        back: Icons.cloud,
                        front: Icons.cloud_upload_outlined,
                        color: Glass.blue,
                        tint: Glass.blueTint,
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Google Drive',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text(_backupStatus,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: s.backupOn ? const Color(0xFFA9E2BC) : Glass.white(0.75))),
                          ],
                        ),
                      ),
                      if (_busy) const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ),
                  if (s.backupOn) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Cadangkan otomatis'),
                      subtitle: Text('Paling sering sekali sehari, saat aplikasi dibuka',
                          style: TextStyle(color: Glass.white(0.75))),
                      value: s.autoBackup,
                      onChanged: s.setAutoBackup,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: PillButton(
                            label: 'Cadangkan sekarang',
                            onPressed: () => _run(() async {
                              final c = await _backup.backupNow();
                              _toast('Cadangan selesai · $c catatan');
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        PillButton(label: 'Pulihkan', primary: false, onPressed: _restore),
                      ],
                    ),
                  ] else if (!_setupOpen) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Catatan dienkripsi dengan sandi cadangan sebelum diunggah ke Google Drive-mu. Pindah atau kehilangan HP, catatan tetap bisa dipulihkan.',
                      style: TextStyle(fontSize: 13.5, height: 1.5, color: Glass.white(0.82)),
                    ),
                    const SizedBox(height: 12),
                    PillButton(label: 'Aktifkan cadangan', onPressed: () => setState(() => _setupOpen = true)),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: _restore,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: const Text('Sudah punya cadangan? Pulihkan'),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pass,
                      obscureText: true,
                      onChanged: (_) => setState(() => _passError = null),
                      decoration: InputDecoration(
                        labelText: 'Buat sandi cadangan (minimal 8 karakter)',
                        errorText: _passError,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Glass.coral.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Glass.coralTint.withValues(alpha: 0.45)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Glass.coralTint, size: 18),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                'Catat sandi ini. Kalau lupa, cadangan tidak bisa dibuka oleh siapa pun, termasuk kami.',
                                style: TextStyle(fontSize: 13, height: 1.45)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        PillButton(
                            label: 'Batal',
                            primary: false,
                            onPressed: () => setState(() {
                                  _setupOpen = false;
                                  _pass.clear();
                                })),
                        const SizedBox(width: 10),
                        Expanded(child: PillButton(label: 'Simpan & aktifkan', onPressed: _enableBackup)),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SectionLabel('Keamanan'),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Buka dengan sidik jari'),
                    value: s.biometricOn,
                    onChanged: s.setBiometricOn,
                  ),
                  Divider(height: 1, color: Glass.white(0.12)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Blokir screenshot'),
                    subtitle: Text('Isi juga tersembunyi di daftar aplikasi terbaru',
                        style: TextStyle(color: Glass.white(0.75))),
                    value: s.secureScreen,
                    onChanged: s.setSecureScreen,
                  ),
                  Divider(height: 1, color: Glass.white(0.12)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kunci otomatis'),
                    trailing: Text(s.autoLockLabel, style: TextStyle(color: Glass.white(0.78))),
                    onTap: () {
                      const opts = AppSettings.autoLockOptions;
                      final i = opts.indexOf(s.autoLockSeconds);
                      s.setAutoLockSeconds(opts[(i + 1) % opts.length]);
                    },
                  ),
                  Divider(height: 1, color: Glass.white(0.12)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ganti PIN'),
                    trailing: Icon(Icons.chevron_right_rounded, color: Glass.white(0.6)),
                    onTap: _changePin,
                  ),
                ],
              ),
            ),

            const SectionLabel('Notifikasi'),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pengingat catatan'),
                    subtitle: Text('$_remindCount catatan punya pengingat',
                        style: TextStyle(color: Glass.white(0.75))),
                    value: s.notifOn,
                    onChanged: (v) async {
                      await s.setNotifOn(v);
                      if (v) await NotificationService.instance.requestPermission();
                      await syncReminders();
                    },
                  ),
                  Divider(height: 1, color: Glass.white(0.12)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Jam pengingat'),
                    trailing: Text(s.notifHourLabel, style: TextStyle(color: Glass.white(0.78))),
                    onTap: () async {
                      const opts = AppSettings.notifHourOptions;
                      final i = opts.indexOf(s.notifHour);
                      await s.setNotifHour(opts[(i + 1) % opts.length]);
                      await syncReminders();
                    },
                  ),
                  const SizedBox(height: 8),
                  PillButton(
                      label: 'Coba notifikasi',
                      icon: Icons.notifications_none_rounded,
                      primary: false,
                      onPressed: _testNotif),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Glass.white(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Glass.white(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_outlined, color: Glass.amberTint, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tanpa akun, tanpa server. Semua catatan hanya tersimpan di HP ini, kecuali cadangan terenkripsi di Google Drive-mu sendiri.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: Glass.white(0.85)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
