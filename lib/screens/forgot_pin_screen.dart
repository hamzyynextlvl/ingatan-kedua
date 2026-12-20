import 'package:flutter/material.dart';

import '../data/app_settings.dart';
import '../data/auth_service.dart';
import '../data/backup_service.dart';
import '../data/note_db.dart';
import '../data/vault_crypto.dart';
import '../theme/glass.dart';
import '../widgets/category_icon.dart';

/// Hasil layar Lupa PIN, dibaca oleh layar kunci.
enum ForgotResult { verifiedDevice, resetDone }

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  bool _confirm = false;
  bool _busy = false;

  bool get _hasBackup => AppSettings.instance.backupOn;

  String get _lastBackup {
    final d = AppSettings.instance.lastBackupAt;
    if (d == null) return 'terakhir';
    return '${d.day}/${d.month}/${d.year}';
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _viaDevice() async {
    final auth = AuthService.instance;
    if (!await auth.deviceHasLock()) {
      _toast('HP ini belum memakai kunci layar. Pakai pilihan reset di bawah.');
      return;
    }
    if (await auth.verifyWithDeviceLock()) {
      await auth.clearPin();
      if (mounted) Navigator.of(context).pop(ForgotResult.verifiedDevice);
    }
  }

  Future<String?> _askBackupPassword() {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sandi cadangan'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Masukkan sandi cadangan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Pulihkan')),
        ],
      ),
    );
  }

  Future<void> _reset() async {
    String? password;
    if (_hasBackup) {
      password = await _askBackupPassword();
      if (password == null || password.isEmpty) return;
    }
    setState(() => _busy = true);
    try {
      // 1. Hapus semua data lokal.
      await NoteDb.instance.wipe();
      await VaultCrypto.instance.wipeKey();
      await AuthService.instance.clearPin();
      final keepNickname = AppSettings.instance.nickname;
      await AppSettings.instance.clearAll();
      await AppSettings.instance.setNickname(keepNickname);
      await AppSettings.instance.setOnboarded(true);

      // 2. Pulihkan dari cadangan kalau ada.
      if (password != null) {
        final count = await BackupService.instance.restore(password);
        _toast('$count catatan dipulihkan. Buat PIN baru.');
      } else {
        await BackupService.instance.forgetKey();
        _toast('Data dihapus. Buat PIN baru.');
      }
      if (mounted) Navigator.of(context).pop(ForgotResult.resetDone);
    } on BackupException catch (e) {
      _toast('${e.message}. Data sudah direset; kamu bisa memulihkan lagi dari Pengaturan.');
      if (mounted) Navigator.of(context).pop(ForgotResult.resetDone);
    } catch (e) {
      debugPrint('Reset gagal: $e');
      _toast('Ada kendala, coba lagi nanti.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resetBody = _hasBackup
        ? 'Catatan di HP ini dihapus, lalu dipulihkan dari cadangan Google Drive ($_lastBackup).'
        : 'Belum ada cadangan, jadi semua catatan di HP ini akan hilang.';
    final resetWarn = _hasBackup
        ? 'Catatan sejak cadangan terakhir akan hilang. Kamu perlu sandi cadangan untuk memulihkan.'
        : 'Semua catatan akan dihapus permanen dan tidak bisa dikembalikan.';

    return GlassScaffold(
      title: 'Lupa PIN?',
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Demi keamanan, PIN tidak tersimpan di mana pun dan tidak bisa dikirim ulang. Pilih salah satu cara ini.',
              style: TextStyle(fontSize: 15, height: 1.55, color: Glass.white(0.82)),
            ),
            const SizedBox(height: 16),
            GlassCard(
              tint: Glass.teal.withValues(alpha: 0.24),
              borderColor: Glass.tealTint.withValues(alpha: 0.6),
              onTap: _viaDevice,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DuotoneTile(
                    back: Icons.phone_android,
                    front: Icons.verified_outlined,
                    color: Glass.teal,
                    tint: Glass.tealTint,
                    size: 44,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Pakai kunci layar HP',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Glass.tealTint.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text('DISARANKAN',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFBDF3EA))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buktikan dengan pola, PIN, atau sidik jari HP ini, lalu buat PIN baru. Semua catatan tetap aman.',
                          style: TextStyle(fontSize: 13.5, height: 1.5, color: Glass.white(0.82)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              tint: Glass.white(0.10),
              onTap: () => setState(() => _confirm = true),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DuotoneTile(
                    back: Icons.cloud,
                    front: Icons.cloud_download_outlined,
                    color: Glass.blue,
                    tint: Glass.blueTint,
                    size: 44,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Reset & pulihkan dari cadangan',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(resetBody,
                            style: TextStyle(fontSize: 13.5, height: 1.5, color: Glass.white(0.82))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_confirm) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Glass.coral.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Glass.coralTint.withValues(alpha: 0.55)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Glass.coralTint, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(resetWarn, style: const TextStyle(height: 1.5))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PillButton(
                              label: 'Batal',
                              primary: false,
                              onPressed: () => setState(() => _confirm = false)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _busy
                              ? const Center(child: CircularProgressIndicator())
                              : PillButton(label: 'Ya, reset', onPressed: _reset),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
