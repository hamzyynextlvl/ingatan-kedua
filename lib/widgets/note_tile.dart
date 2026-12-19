import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/note.dart';
import 'category_icon.dart';

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String daysAgo(DateTime date) {
  final days = _today().difference(DateTime(date.year, date.month, date.day)).inDays;
  if (days <= 0) return 'Hari ini';
  if (days == 1) return 'Kemarin';
  if (days < 30) return '$days hari lalu';
  final months = days ~/ 30;
  if (months < 12) return '$months bulan lalu';
  return '${days ~/ 365} tahun lalu';
}

/// Sisa hari sampai tanggal habis berlaku (negatif = sudah lewat).
int daysUntil(DateTime due) =>
    DateTime(due.year, due.month, due.day).difference(_today()).inDays;

String dueLabel(DateTime? due) {
  if (due == null) return 'Belum diisi';
  final d = daysUntil(due);
  if (d < 0) return 'Lewat ${-d} hari';
  if (d == 0) return 'Habis hari ini';
  if (d <= 60) return '$d hari lagi';
  return 'Sampai ${_bulan[due.month - 1]} ${due.year}';
}

String formatDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

class NoteTile extends StatelessWidget {
  const NoteTile({
    super.key,
    required this.note,
    required this.onTap,
    this.showCategory = false,
  });

  final Note note;
  final VoidCallback onTap;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final cat = categoryByKey(note.category);
    final body = cat.isSecret ? '••••••••' : note.content.replaceAll('\n', ' ');
    final subtitle = <String>[
      if (showCategory) cat.short,
      if (body.isNotEmpty) body,
    ].join(' · ');

    String? trailing;
    var warn = false;
    if (cat.tracksLastTime && note.lastDoneAt != null) {
      trailing = daysAgo(note.lastDoneAt!);
      warn = DateTime.now().difference(note.lastDoneAt!).inDays >= 90;
    } else if (cat.hasDueDate && note.dueAt != null) {
      trailing = dueLabel(note.dueAt);
      warn = daysUntil(note.dueAt!) <= 30;
    }

    return ListTile(
      onTap: onTap,
      leading: CategoryIcon(cat),
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty
          ? null
          : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: warn
                    ? const Color(0xFFE76F51).withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
              ),
              child: Text(trailing,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
    );
  }
}
