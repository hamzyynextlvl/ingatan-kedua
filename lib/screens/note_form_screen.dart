import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_settings.dart';
import '../data/note_db.dart';
import '../data/notification_service.dart';
import '../data/reminders.dart';
import '../models/category.dart';
import '../models/note.dart';
import '../theme/glass.dart';
import '../widgets/category_icon.dart';
import '../widgets/note_tile.dart';

/// Tambah atau ubah catatan, termasuk pengingat (Versi 2).
class NoteFormScreen extends StatefulWidget {
  const NoteFormScreen({super.key, this.note, this.initialCategory});

  final Note? note;
  final String? initialCategory;

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  static const _clipboardLifetime = Duration(seconds: 30);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  late String _category;
  DateTime? _lastDoneAt;
  DateTime? _dueAt;
  int? _remindDays;
  bool _reveal = false;
  bool _confirmDelete = false;

  bool get _isEdit => widget.note != null;

  @override
  void initState() {
    super.initState();
    final n = widget.note;
    _title = TextEditingController(text: n?.title ?? '');
    _content = TextEditingController(text: n?.content ?? '');
    _category = n?.category ?? widget.initialCategory ?? categories.first.key;
    _lastDoneAt = n?.lastDoneAt;
    _dueAt = n?.dueAt;
    _remindDays = n == null ? remindConfigs[_category]?.defaultDays : n.remindDays;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _pickCategory(String key) {
    setState(() {
      _category = key;
      _reveal = false;
      _remindDays = remindConfigs[key]?.defaultDays;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final cat = categoryByKey(_category);
    final lastDone = cat.tracksLastTime ? (_lastDoneAt ?? now) : null;
    final due = cat.hasDueDate ? _dueAt : null;
    final remind = remindConfigs.containsKey(_category) ? _remindDays : null;

    final note = widget.note == null
        ? Note(
            category: _category,
            title: _title.text.trim(),
            content: _content.text.trim(),
            createdAt: now,
            updatedAt: now,
            lastDoneAt: lastDone,
            dueAt: due,
            remindDays: remind,
          )
        : widget.note!.copyWith(
            category: _category,
            title: _title.text.trim(),
            content: _content.text.trim(),
            updatedAt: now,
            lastDoneAt: lastDone,
            dueAt: due,
            remindDays: remind,
            clearLastDone: lastDone == null,
            clearDue: due == null,
            clearRemind: remind == null,
          );
    await NoteDb.instance.save(note);
    if (remind != null && AppSettings.instance.notifOn) {
      await NotificationService.instance.requestPermission();
    }
    if (!mounted) return;
    _toast(_isEdit ? 'Perubahan disimpan' : 'Catatan tersimpan');
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    if (!_confirmDelete) {
      setState(() => _confirmDelete = true);
      return;
    }
    await NoteDb.instance.delete(widget.note!.id!);
    if (!mounted) return;
    _toast('Catatan dihapus');
    Navigator.of(context).pop();
  }

  Future<void> _pickLastDone() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastDoneAt ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _lastDoneAt = picked);
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: _category == 'garansi' ? 'Garansi sampai' : 'Berlaku sampai',
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) setState(() => _dueAt = picked);
  }

  Future<void> _copyContent() async {
    final text = _content.text;
    await Clipboard.setData(ClipboardData(text: text));
    final secret = categoryByKey(_category).isSecret;
    if (secret) {
      Timer(_clipboardLifetime, () async {
        final current = await Clipboard.getData(Clipboard.kTextPlain);
        if (current?.text == text) {
          await Clipboard.setData(const ClipboardData(text: ''));
        }
      });
    }
    _toast(secret ? 'Disalin · terhapus dari clipboard dalam 30 detik' : 'Isi catatan disalin');
  }

  String _remindSubtitle() {
    if (_remindDays == null) return 'Mati';
    final draft = Note(
      category: _category,
      title: '',
      content: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      lastDoneAt: _lastDoneAt ?? DateTime.now(),
      dueAt: _dueAt,
      remindDays: _remindDays,
    );
    final info = remindInfo(draft);
    final hour = AppSettings.instance.notifHourLabel;
    if (info == null) return 'Isi tanggal dulu supaya bisa diingatkan';
    if (info.notifyIn <= 0) return 'Aktif · notifikasi berikutnya hari ini, $hour';
    final at = today().add(Duration(days: info.notifyIn));
    return 'Notifikasi ${formatDate(at)}, $hour';
  }

  @override
  Widget build(BuildContext context) {
    final cat = categoryByKey(_category);
    final cfg = remindConfigs[_category];
    return GlassScaffold(
      title: _isEdit ? 'Ubah catatan' : 'Catatan baru',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: PillButton(label: 'Simpan', icon: Icons.check_rounded, height: 44, onPressed: _save),
        ),
      ],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const SectionLabel('Kategori'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    avatar: CategoryIcon(c, size: 24),
                    label: Text(c.short),
                    selected: c.key == _category,
                    selectedColor: c.color.withValues(alpha: 0.55),
                    backgroundColor: Glass.white(0.10),
                    side: BorderSide(color: c.key == _category ? c.tint : Glass.white(0.25)),
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                    onSelected: (_) => _pickCategory(c.key),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Judul'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            if (cat.isSecret) ...[
              TextFormField(
                controller: _content,
                obscureText: !_reveal,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Isi rahasia',
                  hintText: cat.hint,
                  suffixIcon: TextButton(
                    onPressed: () => setState(() => _reveal = !_reveal),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: Text(_reveal ? 'Sembunyikan' : 'Lihat'),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.verified_user_outlined, size: 16, color: cat.tint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Terenkripsi di HP ini · salinan dihapus dari clipboard setelah 30 detik',
                      style: TextStyle(fontSize: 12.5, color: Glass.white(0.78))),
                ),
              ]),
            ] else
              TextFormField(
                controller: _content,
                minLines: 4,
                maxLines: 10,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Isi',
                  hintText: cat.hint,
                  alignLabelWithHint: true,
                ),
              ),
            if (_category == 'password') ...[
              const SizedBox(height: 12),
              _Notice(
                color: Glass.coral,
                tint: Glass.coralTint,
                icon: Icons.warning_amber_rounded,
                text: 'Tulis petunjuknya saja. Password asli simpan di Brankas atau password manager.',
              ),
            ],
            if (cat.hasDueDate) ...[
              const SizedBox(height: 16),
              _InfoCard(
                category: cat,
                title: _category == 'garansi' ? 'Garansi sampai' : 'Berlaku sampai',
                subtitle: _dueAt == null ? 'Belum diisi' : '${formatDate(_dueAt!)} · ${dueLabel(_dueAt)}',
                onTap: _pickDue,
                action: PillButton(label: 'Pilih', primary: false, height: 44, onPressed: _pickDue),
              ),
            ],
            if (cat.tracksLastTime) ...[
              const SizedBox(height: 16),
              _InfoCard(
                category: cat,
                title: 'Terakhir dilakukan',
                subtitle: _lastDoneAt == null
                    ? 'Hari ini'
                    : '${formatDate(_lastDoneAt!)} · ${daysAgo(_lastDoneAt!)}',
                onTap: _pickLastDone,
                action: PillButton(
                    label: 'Baru saja',
                    primary: false,
                    height: 44,
                    onPressed: () => setState(() => _lastDoneAt = DateTime.now())),
              ),
            ],
            if (cfg != null) ...[
              const SizedBox(height: 16),
              _reminderCard(cfg),
            ],
            if (_isEdit) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: PillButton(
                        label: 'Salin isi',
                        icon: Icons.copy_rounded,
                        primary: false,
                        onPressed: _copyContent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PillButton(
                        label: _confirmDelete ? 'Ketuk lagi' : 'Hapus',
                        icon: Icons.delete_outline_rounded,
                        primary: false,
                        danger: true,
                        onPressed: _delete),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _reminderCard(RemindConfig cfg) {
    final on = _remindDays != null;
    return GlassCard(
      radius: 22,
      tint: const Color(0xFFE9A23B).withValues(alpha: 0.16),
      borderColor: Glass.amberTint.withValues(alpha: 0.45),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DuotoneTile(
                back: Icons.notifications,
                front: Icons.notifications_none_rounded,
                color: Color(0xFFE9A23B),
                tint: Glass.amberTint,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pengingat',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(_remindSubtitle(),
                        style: TextStyle(fontSize: 12.5, height: 1.4, color: Glass.white(0.8))),
                  ],
                ),
              ),
              Switch(
                value: on,
                onChanged: (v) => setState(() => _remindDays = v ? cfg.defaultDays : null),
              ),
            ],
          ),
          if (on) ...[
            const SizedBox(height: 12),
            Text(cfg.label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: Glass.white(0.85))),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                children: [
                  for (final (days, label) in cfg.options) ...[
                    if (days != cfg.options.first.$1) const SizedBox(width: 8),
                    Expanded(
                      child: PillButton(
                        label: label,
                        primary: _remindDays == days,
                        height: 44,
                        onPressed: () => setState(() => _remindDays = days),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.color, required this.tint, required this.icon, required this.text});

  final Color color;
  final Color tint;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tint.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        Icon(icon, color: tint, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4))),
      ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.action,
  });

  final Category category;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      tint: category.color.withValues(alpha: 0.24),
      borderColor: category.tint.withValues(alpha: 0.5),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, color: Glass.white(0.8))),
                Text(subtitle,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          action,
        ],
      ),
    );
  }
}
