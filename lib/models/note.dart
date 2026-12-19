class Note {
  final int? id;
  final String category;
  final String title;

  /// Selalu teks biasa di dalam aplikasi. Untuk kategori Brankas,
  /// isi ini dienkripsi oleh NoteDb sebelum masuk database.
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Kategori "Terakhir kali": kapan terakhir dilakukan.
  final DateTime? lastDoneAt;

  /// Kategori "Dokumen" dan "Garansi": tanggal habis berlaku.
  final DateTime? dueAt;

  /// Pengingat (Versi 2), dalam hari:
  /// - Dokumen/Garansi: berapa hari SEBELUM tanggal habis.
  /// - Terakhir kali: ulang TIAP berapa hari.
  /// null = pengingat mati.
  final int? remindDays;

  const Note({
    this.id,
    required this.category,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.lastDoneAt,
    this.dueAt,
    this.remindDays,
  });

  Note copyWith({
    int? id,
    String? category,
    String? title,
    String? content,
    DateTime? updatedAt,
    DateTime? lastDoneAt,
    DateTime? dueAt,
    int? remindDays,
    bool clearLastDone = false,
    bool clearDue = false,
    bool clearRemind = false,
    bool clearId = false,
  }) {
    return Note(
      id: clearId ? null : (id ?? this.id),
      category: category ?? this.category,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDoneAt: clearLastDone ? null : (lastDoneAt ?? this.lastDoneAt),
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      remindDays: clearRemind ? null : (remindDays ?? this.remindDays),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'category': category,
        'title': title,
        'content': content,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'last_done_at': lastDoneAt?.millisecondsSinceEpoch,
        'due_at': dueAt?.millisecondsSinceEpoch,
        'remind_days': remindDays,
      };

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);

  factory Note.fromMap(Map<String, Object?> map) => Note(
        id: map['id'] as int?,
        category: map['category'] as String,
        title: map['title'] as String,
        content: map['content'] as String,
        createdAt: _date(map['created_at'])!,
        updatedAt: _date(map['updated_at'])!,
        lastDoneAt: _date(map['last_done_at']),
        dueAt: _date(map['due_at']),
        remindDays: map['remind_days'] as int?,
      );
}
