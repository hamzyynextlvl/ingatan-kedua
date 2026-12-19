import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Enkripsi isi Brankas dengan AES-256-GCM.
///
/// Kuncinya acak (256 bit), dibuat sekali, dan disimpan di penyimpanan aman
/// bawaan HP (Android Keystore / iOS Keychain), bukan di database.
/// Jadi kalau file database tersalin keluar (misalnya lewat backup),
/// isi Brankas tetap tidak terbaca.
class VaultCrypto {
  VaultCrypto._();
  static final VaultCrypto instance = VaultCrypto._();

  static const _keyName = 'vault_key_v1';
  static const _prefix = 'enc1:';

  final _algorithm = AesGcm.with256bits();
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  SecretKey? _key;

  Future<SecretKey> _secretKey() async {
    if (_key != null) return _key!;
    final saved = await _storage.read(key: _keyName);
    if (saved != null) {
      _key = SecretKey(base64Decode(saved));
    } else {
      final fresh = await _algorithm.newSecretKey();
      final bytes = await fresh.extractBytes();
      await _storage.write(key: _keyName, value: base64Encode(bytes));
      _key = fresh;
    }
    return _key!;
  }

  bool isEncrypted(String value) => value.startsWith(_prefix);

  /// Hapus kunci Brankas (reset total). Isi Brankas lama tidak bisa dibuka lagi.
  Future<void> wipeKey() async {
    _key = null;
    await _storage.delete(key: _keyName);
  }

  Future<String> encrypt(String plain) async {
    final box = await _algorithm.encrypt(
      utf8.encode(plain),
      secretKey: await _secretKey(),
    );
    return _prefix + base64Encode(box.concatenation());
  }

  Future<String> decrypt(String stored) async {
    if (!isEncrypted(stored)) return stored;
    final bytes = base64Decode(stored.substring(_prefix.length));
    final box = SecretBox.fromConcatenation(
      bytes,
      nonceLength: _algorithm.nonceLength,
      macLength: _algorithm.macAlgorithm.macLength,
    );
    final clear = await _algorithm.decrypt(box, secretKey: await _secretKey());
    return utf8.decode(clear);
  }
}
