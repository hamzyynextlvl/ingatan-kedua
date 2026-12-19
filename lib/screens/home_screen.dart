import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/app_settings.dart';
import '../data/note_db.dart';
import '../data/reminders.dart';
import '../models/category.dart';
import '../models/note.dart';
import '../theme/glass.dart';
import '../widgets/category_icon.dart';
import '../widgets/note_tile.dart';
import 'note_form_screen.dart';
import 'note_list_screen.dart';
import 'settings_screen.dart';

/// Beranda: sapaan, cadangan, "Segera", 9 kategori, dan pencarian.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _SoonItem {
  final Note note;
  final RemindInfo info;
  const _SoonItem(this.note, this.info);
}

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

class _HomeScreenState extends State<HomeScreen> {
  final _db = NoteDb.instance;
  final _settings = AppSettings.instance;
  final _searchCtrl = TextEditingController();

  Map<String, int> _counts = {};
  List<Note> _results = [];
  List<_SoonItem> _soon = [];
  bool _soonAll = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettings);
    _refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final w = AppState.pendingWelcome;
      if (w != null && mounted) {
        AppState.pendingWelcome = null;
        _toast(w);
      }
    });
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettings);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _refresh() async {
    final counts = await _db.countPerCategory();
    final all = await _db.all();
    final results = _query.isEmpty ? <Note>[] : await _db.search(_query);
    final soon = <_SoonItem>[];
    for (final n in all) {
      final info = remindInfo(n);
      if (info != null && isSoon(info)) soon.add(_SoonItem(n, info));
    }
    soon.sort((a, b) => a.info.dueIn.compareTo(b.info.dueIn));
    if (!mounted) return;
    setState(() {
      _counts = counts;
      _results = results;
      _soon = soon;
    });
  }

  void _onSearch(String value) {
    _query = value.trim();
    _refresh();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    _refresh();
  }

  Future<void> _markDone(Note n) async {
    await _db.save(n.copyWith(lastDoneAt: DateTime.now(), updatedAt: DateTime.now()));
    _toast('Dicatat! Diingatkan lagi ${intervalLabel(n.remindDays ?? 90)} lagi');
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${_hari[now.weekday - 1]}, ${now.day} ${_bulan[now.month - 1]}';
    final nick = _settings.nickname;
    final title = nick.isNotEmpty && _settings.greetOn ? 'Halo, $nick' : 'Ingatan Kedua';
    final total = _counts.values.fold<int>(0, (a, b) => a + b);

    return GlassScaffold(
      showAppBar: false,
      floatingActionButton: _query.isEmpty
          ? GlassCard(
              radius: 999,
              tint: Glass.white(0.2),
              borderColor: Glass.white(0.45),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              onTap: () => _open(const NoteFormScreen()),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Catatan baru',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(date, style: TextStyle(fontSize: 13, color: Glass.white(0.78))),
                      const SizedBox(height: 2),
                      Text(title,
                          style: const TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    ],
                  ),
                ),
                GlassIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: 'Pengaturan',
                  onPressed: () => _open(const SettingsScreen()),
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  icon: Icons.lock_outline_rounded,
                  tooltip: 'Kunci aplikasi',
                  onPressed: AppState.lock,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _searchBar(),
            const SizedBox(height: 16),
            if (_query.isEmpty) ..._homeContent(total) else ..._resultsContent(),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return GlassCard(
      radius: 26,
      padding: const EdgeInsets.only(left: 18, right: 6),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: Glass.white(0.8)),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  hintText: 'Cari semua catatan…',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _searchCtrl.clear();
                  _onSearch('');
                },
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _homeContent(int total) {
    final shown = _soonAll ? _soon : _soon.take(3).toList();
    return [
      if (!_settings.backupOn) ...[
        GlassCard(
          radius: 20,
          tint: Glass.blue.withValues(alpha: 0.2),
          borderColor: Glass.blueTint.withValues(alpha: 0.45),
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            children: [
              const DuotoneTile(
                back: Icons.cloud,
                front: Icons.cloud_upload_outlined,
                color: Glass.blue,
                tint: Glass.blueTint,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Amankan catatanmu, yuk',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    Text('Cadangkan ke Google Drive, gratis kok',
                        style: TextStyle(fontSize: 12.5, color: Glass.white(0.8))),
                  ],
                ),
              ),
              PillButton(
                label: 'Aktifkan',
                height: 40,
                onPressed: () => _open(const SettingsScreen(openBackupSetup: true)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
      if (_soon.isNotEmpty) ...[
        SectionLabel(
          'Segera',
          trailing: _soon.length > 3
              ? TextButton(
                  onPressed: () => setState(() => _soonAll = !_soonAll),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: Text(_soonAll ? 'Lebih sedikit' : 'Lihat semua (${_soon.length})',
                      style: const TextStyle(decoration: TextDecoration.underline)),
                )
              : null,
        ),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Glass.white(0.12)),
                _soonRow(shown[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
      SectionLabel('Kategori',
          trailing: Text('$total catatan',
              style: TextStyle(fontSize: 13, color: Glass.white(0.72)))),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 122,
        ),
        itemCount: categories.length,
        itemBuilder: (context, i) {
          final cat = categories[i];
          final count = _counts[cat.key] ?? 0;
          return GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(12),
            onTap: () => _open(NoteListScreen(category: cat)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryIcon(cat),
                const Spacer(),
                Text(cat.short,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.25)),
                Text('$count catatan',
                    style: TextStyle(fontSize: 12, color: Glass.white(0.75))),
              ],
            ),
          );
        },
      ),
    ];
  }

  Widget _soonRow(_SoonItem item) {
    final n = item.note;
    final r = item.info;
    final cat = categoryByKey(n.category);
    final urgent = r.dueIn <= 7;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _open(NoteFormScreen(note: n)),
              borderRadius: BorderRadius.circular(14),
              child: Row(
                children: [
                  CategoryIcon(cat),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        Text(soonLabel(n, r),
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: urgent ? const Color(0xFFFFC7B8) : const Color(0xFFFFE2B0))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!r.before)
            Semantics(
              label: 'Tandai ${n.title} sudah dilakukan',
              child: PillButton(
                label: 'Sudah',
                icon: Icons.check_rounded,
                primary: false,
                height: 40,
                onPressed: () => _markDone(n),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _resultsContent() {
    if (_results.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Center(
            child: Text('Tidak ada yang cocok. Coba kata lain.',
                style: TextStyle(color: Glass.white(0.78))),
          ),
        ),
      ];
    }
    return [
      Text('${_results.length} hasil untuk “$_query”',
          style: TextStyle(fontSize: 13, color: Glass.white(0.78))),
      const SizedBox(height: 10),
      GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < _results.length; i++) ...[
              if (i > 0) Divider(height: 1, color: Glass.white(0.12)),
              NoteTile(
                note: _results[i],
                showCategory: true,
                onTap: () => _open(NoteFormScreen(note: _results[i])),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
