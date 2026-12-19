import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/note.dart';
import 'sync.dart';
import 'vault_crypto.dart';

/// Penyimpanan catatan di HP (SQLite). Tidak ada data yang dikirim ke server.
/// Isi catatan kategori Brankas dienkripsi sebelum disimpan.
class NoteDb {
  NoteDb._();
  static final NoteDb instance = NoteDb._();

  static const _fileName = 'ingatan_kedua.db';

  final _crypto = VaultCrypto.instance;
  Database? _db;

  Future<Database> get _database async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), _fileName),
      version: 3,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE notes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category TEXT NOT NULL,
          title TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          last_done_at INTEGER,
          due_at INTEGER,
          remind_days INTEGER
        )
      '''),
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE notes ADD COLUMN due_at INTEGER');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE notes ADD COLUMN remind_days INTEGER');
        }
      },
    );
    return _db!;
  }

  Future<Note> _fromRow(Map<String, Object?> row) async {
    final note = Note.fromMap(row);
    if (_crypto.isEncrypted(note.content)) {
      return note.copyWith(content: await _crypto.decrypt(note.content));
    }
    return note;
  }

  Future<List<Note>> _rows(List<Map<String, Object?>> rows) =>
      Future.wait(rows.map(_fromRow));

  Future<List<Note>> all() async {
    final db = await _database;
    return _rows(await db.query('notes', orderBy: 'updated_at DESC'));
  }

  Future<List<Note>> byCategory(String category) async {
    final db = await _database;
    final byDue = categoryByKey(category).hasDueDate;
    final rows = await db.query(
      'notes',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: byDue ? 'due_at IS NULL, due_at ASC' : 'updated_at DESC',
    );
    return _rows(rows);
  }

  /// Isi Brankas terenkripsi, jadi yang dicari hanya judulnya.
  Future<List<Note>> search(String query) async {
    final db = await _database;
    final q = '%${query.trim()}%';
    final rows = await db.query(
      'notes',
      where: "title LIKE ? OR (category != 'brankas' AND content LIKE ?)",
      whereArgs: [q, q],
      orderBy: 'updated_at DESC',
    );
    return _rows(rows);
  }

  Future<Map<String, int>> countPerCategory() async {
    final db = await _database;
    final rows = await db.rawQuery(
        'SELECT category, COUNT(*) AS total FROM notes GROUP BY category');
    return {
      for (final r in rows) r['category'] as String: r['total'] as int,
    };
  }

  Future<void> _write(Note note) async {
    final db = await _database;
    final secret = categoryByKey(note.category).isSecret;
    final stored = secret
        ? note.copyWith(content: await _crypto.encrypt(note.content))
        : note;
    final map = stored.toMap();
    if (note.id == null) {
      map.remove('id');
      await db.insert('notes', map);
    } else {
      await db.update('notes', map, where: 'id = ?', whereArgs: [note.id]);
    }
  }

  Future<void> save(Note note) async {
    await _write(note);
    await syncAfterChange();
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
    await syncAfterChange();
  }

  /// Ganti semua catatan (dipakai saat memulihkan dari cadangan).
  Future<void> replaceAll(List<Note> notes) async {
    final db = await _database;
    await db.delete('notes');
    for (final n in notes) {
      await _write(n.copyWith(clearId: true));
    }
    await syncAfterChange();
  }

  /// Hapus file database sepenuhnya (reset karena lupa PIN).
  Future<void> wipe() async {
    await _db?.close();
    _db = null;
    await deleteDatabase(join(await getDatabasesPath(), _fileName));
  }
}
