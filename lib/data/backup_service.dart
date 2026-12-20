import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

import '../models/note.dart';
import 'app_settings.dart';
import 'note_db.dart';

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Cadangan terenkripsi ke Google Drive milik pengguna sendiri.
///
/// - File disimpan di folder khusus aplikasi (appDataFolder): tidak terlihat
///   di Drive pengguna dan tidak bisa dibaca aplikasi lain.
/// - Isi dienkripsi AES-256-GCM dengan kunci dari SANDI CADANGAN pengguna
///   (PBKDF2, 150.000 putaran). Google tidak bisa membacanya.
/// - Kalau sandi cadangan lupa, cadangan tidak bisa dibuka oleh siapa pun.
class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  static const _fileName = 'ingatan_kedua_backup.json';
  static const _keyName = 'backup_key_v1';
  static const _saltName = 'backup_salt_v1';

  final _signIn = GoogleSignIn(scopes: [drive.DriveApi.driveAppdataScope]);
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final _aes = AesGcm.with256bits();
  final _kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 150000, bits: 256);

  Future<String?> accountEmail() async =>
      (_signIn.currentUser ?? await _signIn.signInSilently())?.email;

  Future<drive.DriveApi> _api({required bool interactive}) async {
    GoogleSignInAccount? account;
    try {
      account = await _signIn.signInSilently();
      if (account == null && interactive) account = await _signIn.signIn();
    } on PlatformException catch (e) {
      throw BackupException(_friendlySignInError(e));
    }
    if (account == null) throw BackupException('Login Google dibatalkan');
    final dynamic client;
    try {
      client = await _signIn.authenticatedClient();
    } on PlatformException catch (e) {
      throw BackupException(_friendlySignInError(e));
    } catch (e) {
      throw BackupException('Tidak bisa terhubung ke Google Drive (${_short(e)})');
    }
    if (client == null) throw BackupException('Tidak bisa terhubung ke Google Drive');
    return drive.DriveApi(client);
  }

  /// Jalankan panggilan ke Drive dan ubah error-nya jadi pesan yang jelas.
  Future<T> _drive<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on drive.DetailedApiRequestError catch (e) {
      final s = e.status;
      if (s == 401) throw BackupException('Sesi Google habis. Coba lagi ya.');
      if (s == 403) {
        throw BackupException(
            'Google Drive menolak akses ($s). Pastikan izin Drive dicentang saat login.');
      }
      throw BackupException('Google Drive sedang bermasalah ($s). Coba lagi nanti.');
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException('Gagal menghubungi Google Drive (${_short(e)})');
    }
  }

  static String _short(Object e) {
    final t = e.toString().replaceAll('\n', ' ');
    return t.length > 90 ? '${t.substring(0, 90)}…' : t;
  }

  /// Ubah kode error Google Sign-In jadi pesan yang bisa dipahami pengguna.
  String _friendlySignInError(PlatformException e) {
    final text = '${e.code} ${e.message ?? ''}';
    if (text.contains('network') || text.contains(': 7:')) {
      return 'Tidak ada koneksi internet. Coba lagi nanti.';
    }
    if (text.contains('12501') || text.contains('canceled')) {
      return 'Login Google dibatalkan';
    }
    if (text.contains(': 10:') || text.contains('10:')) {
      // DEVELOPER_ERROR: aplikasi belum didaftarkan di Google Cloud (SHA-1/paket).
      return 'Cadangan Google Drive belum tersedia di versi uji coba ini. Catatanmu tetap aman di HP.';
    }
    return 'Login Google gagal (${e.code}). Coba lagi nanti.';
  }

  Future<SecretKey> _derive(String password, List<int> salt) =>
      _kdf.deriveKeyFromPassword(password: password, nonce: salt);

  List<int> _randomBytes(int n) {
    final r = Random.secure();
    return List<int>.generate(n, (_) => r.nextInt(256));
  }

  /// Simpan kunci turunan sandi cadangan di penyimpanan aman,
  /// supaya cadangan otomatis tidak perlu menanyakan sandi lagi.
  Future<void> setPassword(String password) async {
    final salt = _randomBytes(16);
    final key = await _derive(password, salt);
    await _storage.write(key: _saltName, value: base64Encode(salt));
    await _storage.write(
        key: _keyName, value: base64Encode(await key.extractBytes()));
  }

  Future<bool> hasPassword() async => (await _storage.read(key: _keyName)) != null;

  Future<drive.File?> _findFile(drive.DriveApi api) async {
    final list = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_fileName'",
      $fields: 'files(id, modifiedTime)',
    );
    final files = list.files ?? [];
    return files.isEmpty ? null : files.first;
  }

  /// Unggah cadangan. Mengembalikan jumlah catatan yang dicadangkan.
  Future<int> backupNow({bool interactive = true}) async {
    final keyB64 = await _storage.read(key: _keyName);
    final saltB64 = await _storage.read(key: _saltName);
    if (keyB64 == null || saltB64 == null) {
      throw BackupException('Sandi cadangan belum diatur');
    }
    final notes = await NoteDb.instance.all();
    final plain = jsonEncode({
      'v': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'profile': AppSettings.instance.exportProfile(),
      'notes': notes.map((n) => n.toMap()..remove('id')).toList(),
    });
    final box = await _aes.encrypt(
      utf8.encode(plain),
      secretKey: SecretKey(base64Decode(keyB64)),
    );
    final payload = utf8.encode(jsonEncode({
      'v': 1,
      'salt': saltB64,
      'data': base64Encode(box.concatenation()),
    }));

    final api = await _api(interactive: interactive);
    final media = drive.Media(Stream.value(payload), payload.length,
        contentType: 'application/json');
    await _drive(() async {
      final existing = await _findFile(api);
      if (existing?.id == null) {
        await api.files.create(
          drive.File()
            ..name = _fileName
            ..parents = ['appDataFolder'],
          uploadMedia: media,
        );
      } else {
        await api.files.update(drive.File(), existing!.id!, uploadMedia: media);
      }
    });
    await AppSettings.instance.setLastBackupAt(DateTime.now());
    return notes.length;
  }

  /// Pulihkan dari cadangan. Melempar BackupException kalau sandi salah
  /// atau cadangan tidak ada. Mengembalikan jumlah catatan yang dipulihkan.
  Future<int> restore(String password) async {
    final api = await _api(interactive: true);
    final file = await _drive(() => _findFile(api));
    if (file?.id == null) throw BackupException('Belum ada cadangan di akun Google ini');

    final builder = BytesBuilder();
    await _drive(() async {
      final media = await api.files.get(file!.id!,
          downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
      await for (final chunk in media.stream) {
        builder.add(chunk);
      }
    });
    final outer = jsonDecode(utf8.decode(builder.takeBytes())) as Map<String, dynamic>;
    final salt = base64Decode(outer['salt'] as String);
    final key = await _derive(password, salt);

    final List<int> clear;
    try {
      final box = SecretBox.fromConcatenation(
        base64Decode(outer['data'] as String),
        nonceLength: _aes.nonceLength,
        macLength: _aes.macAlgorithm.macLength,
      );
      clear = await _aes.decrypt(box, secretKey: key);
    } on SecretBoxAuthenticationError {
      throw BackupException('Sandi cadangan salah');
    }

    final data = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    final notes = (data['notes'] as List)
        .map((m) => Note.fromMap(Map<String, Object?>.from(m as Map)))
        .toList();
    await NoteDb.instance.replaceAll(notes);
    final profile = data['profile'];
    if (profile is Map) {
      await AppSettings.instance.importProfile(Map<String, dynamic>.from(profile));
    }

    // Simpan kunci supaya cadangan berikutnya memakai sandi yang sama.
    await _storage.write(key: _saltName, value: base64Encode(salt));
    await _storage.write(key: _keyName, value: base64Encode(await key.extractBytes()));
    await AppSettings.instance.setBackupOn(true);
    return notes.length;
  }

  Future<void> forgetKey() async {
    await _storage.delete(key: _keyName);
    await _storage.delete(key: _saltName);
  }

  Future<void> signOut() => _signIn.signOut();
}
