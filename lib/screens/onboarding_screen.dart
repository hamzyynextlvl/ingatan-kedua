import 'package:flutter/material.dart';

import '../data/app_settings.dart';
import '../models/category.dart';
import '../theme/glass.dart';
import '../widgets/app_logo.dart';
import '../widgets/category_icon.dart';
import '../widgets/profile_avatar.dart';

/// Perkenalan untuk pengguna baru: 3 slide + nama panggilan.
/// Setelah selesai, lanjut ke pembuatan PIN.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  final String title;
  final String body;
  final String chip;
  final List<(String, double, double, double)> tiles; // kategori, x, y, ukuran
  const _Slide(this.title, this.body, this.chip, this.tiles);
}

const _slides = [
  _Slide(
    'Ingatan kedua untuk hal\u2011hal kecil',
    'Password wifi, ukuran kasur, kapan terakhir cuci AC. Simpan sekali, temukan lagi dalam dua ketukan.',
    'Kasur · 160 × 200 cm',
    [('ukuran', 46.0, 34.0, 76.0), ('lokasi', 168.0, 58.0, 88.0), ('terakhir', 96.0, 118.0, 72.0)],
  ),
  _Slide(
    'Tetap di HP-mu',
    'Tanpa akun dan tanpa server. Catatan hanya tersimpan di HP ini, dan isi Brankas dienkripsi.',
    'Terenkripsi di HP ini',
    [('brankas', 98.0, 36.0, 104.0), ('garansi', 196.0, 112.0, 64.0), ('password', 40.0, 118.0, 60.0)],
  ),
  _Slide(
    'Diingatkan sebelum terlambat',
    'Pajak motor hampir habis? Sudah 3 bulan belum cuci AC? Ingatan Kedua yang mengingatkan.',
    'Pajak motor · 12 hari lagi',
    [('dokumen', 52.0, 40.0, 92.0), ('terakhir', 166.0, 50.0, 72.0), ('orang', 172.0, 128.0, 56.0)],
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  final _name = TextEditingController();
  int _index = 0;
  bool _showInfo = false;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _goTo(int i) => _pages.animateToPage(i,
      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);

  Future<void> _finish({required bool saveName}) async {
    await AppSettings.instance.setNickname(saveName ? _name.text : '');
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      showAppBar: false,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  const AppWordmark(),
                  const Spacer(),
                  if (_index < 3)
                    PillButton(
                        label: 'Lewati',
                        primary: false,
                        height: 44,
                        onPressed: () => _goTo(3)),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final s in _slides) _SlidePage(slide: s),
                  _namePage(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Semantics(
                  label: 'Langkah ${_index + 1} dari 4',
                  child: Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          width: i == _index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? Colors.white : Glass.white(0.35),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                if (_index == 3) ...[
                  TextButton(
                    onPressed: () => _finish(saveName: false),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text('Nanti saja'),
                  ),
                  const SizedBox(width: 4),
                ],
                PillButton(
                  label: _index < 3 ? 'Lanjut' : 'Buat PIN',
                  icon: Icons.arrow_forward_rounded,
                  height: 56,
                  onPressed: () => _index < 3 ? _goTo(_index + 1) : _finish(saveName: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _namePage() {
    final s = AppSettings.instance;
    return ListView(
      padding: const EdgeInsets.only(top: 24),
      children: [
        Center(
          child: ValueListenableBuilder(
            valueListenable: _name,
            builder: (_, value, __) => Column(
              children: [
                ProfileAvatar(nickname: value.text, color: s.avatarColor, size: 112),
                const SizedBox(height: 18),
                GlassCard(
                  radius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  tint: Glass.white(0.18),
                  child: Text(
                    value.text.trim().isEmpty ? 'Halo!' : 'Halo, ${value.text.trim()}!',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            const Expanded(
              child: Text('Siapa nama panggilanmu?',
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2)),
            ),
            IconButton(
              tooltip: 'Info nama panggilan',
              onPressed: () => setState(() => _showInfo = !_showInfo),
              icon: Icon(Icons.info_outline_rounded, color: Glass.white(0.8)),
            ),
          ],
        ),
        if (_showInfo)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Dipakai untuk menyapamu di beranda dan hanya tersimpan di HP ini. Bisa diubah kapan saja di Pengaturan.',
              style: TextStyle(fontSize: 12, height: 1.5, color: Glass.white(0.75)),
            ),
          ),
        const SizedBox(height: 18),
        TextField(
          controller: _name,
          maxLength: 20,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            hintText: 'Misalnya: Rina',
            counterText: '',
            semanticCounterText: 'Nama panggilan',
          ),
        ),
      ],
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Center(
            child: SizedBox(
              width: 300,
              height: 260,
              child: Stack(
                children: [
                  const Positioned(
                    left: 30,
                    top: 16,
                    width: 240,
                    height: 210,
                    child: GlassCard(radius: 40, child: SizedBox.expand()),
                  ),
                  for (final (key, x, y, size) in slide.tiles)
                    Positioned(
                      left: x,
                      top: y,
                      child: CategoryIcon(categoryByKey(key), size: size),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 206,
                    child: Center(
                      child: GlassCard(
                        radius: 999,
                        tint: Glass.white(0.2),
                        borderColor: Glass.white(0.45),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Text(slide.chip,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(slide.title,
            style: const TextStyle(
                fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2)),
        const SizedBox(height: 10),
        Text(slide.body,
            style: TextStyle(fontSize: 15.5, height: 1.55, color: Glass.white(0.82))),
      ],
    );
  }
}
