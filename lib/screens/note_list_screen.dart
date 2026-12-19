import 'package:flutter/material.dart';

import '../data/note_db.dart';
import '../models/category.dart';
import '../models/note.dart';
import '../theme/glass.dart';
import '../widgets/category_icon.dart';
import '../widgets/note_tile.dart';
import 'note_form_screen.dart';

/// Daftar catatan dalam satu kategori.
class NoteListScreen extends StatefulWidget {
  const NoteListScreen({super.key, required this.category});

  final Category category;

  @override
  State<NoteListScreen> createState() => _NoteListScreenState();
}

class _NoteListScreenState extends State<NoteListScreen> {
  List<Note>? _notes;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final notes = await NoteDb.instance.byCategory(widget.category.key);
    if (mounted) setState(() => _notes = notes);
  }

  Future<void> _open({Note? note}) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => NoteFormScreen(note: note, initialCategory: widget.category.key),
    ));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final notes = _notes;
    return GlassScaffold(
      title: cat.name,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: CategoryIcon(cat, size: 40),
        ),
      ],
      floatingActionButton: GlassCard(
        radius: 999,
        tint: Glass.white(0.2),
        borderColor: Glass.white(0.45),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        onTap: () => _open(),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text('Catatan baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: notes == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              children: [
                Text('${notes.length} catatan',
                    style: TextStyle(fontSize: 13, color: Glass.white(0.75))),
                const SizedBox(height: 14),
                if (cat.isSecret) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cat.color.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cat.tint.withValues(alpha: 0.4)),
                    ),
                    child: Row(children: [
                      Icon(Icons.verified_user_outlined, color: cat.tint, size: 18),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                            'Isi brankas terenkripsi dan disembunyikan. Buka catatan untuk melihat.',
                            style: TextStyle(fontSize: 13, height: 1.4)),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                ],
                if (notes.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: Column(
                      children: [
                        CategoryIcon(cat, size: 64),
                        const SizedBox(height: 12),
                        const Text('Belum ada catatan di sini',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(cat.hint,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Glass.white(0.75))),
                      ],
                    ),
                  )
                else
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < notes.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: Glass.white(0.12)),
                          NoteTile(note: notes[i], onTap: () => _open(note: notes[i])),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
