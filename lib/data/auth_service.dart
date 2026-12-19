import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Mengurus PIN dan sidik jari/wajah.
/// PIN tidak pernah disimpan apa adanya: yang disimpan hanya hash + salt,
/// di penyimpanan aman bawaan HP (Android Keystore / iOS Keychain).
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _hashKey = 'pin_hash';
  static const _saltKey = 'pin_salt';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final _localAuth = LocalAuthentication();

  Future<bool> hasPin() async => (await _storage.read(key: _hashKey)) != null;

  Future<void> setPin(String pin) async {
    final salt = _randomSalt();
    await _storage.write(key: _saltKey, value: salt);
    await _storage.write(key: _hashKey, value: _hash(pin, salt));
  }

  Future<bool> checkPin(String pin) async {
    final salt = await _storage.read(key: _saltKey);
    final saved = await _storage.read(key: _hashKey);
    if (salt == null || saved == null) return false;
    return _hash(pin, salt) == saved;
  }

  Future<bool> canUseBiometric() async {
    try {
      return await _localAuth.canCheckBiometrics &&
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> unlockWithBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Buka Ingatan Kedua',
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (_) {
      return false;
    }
  }

  /// Lupa PIN: buktikan dengan kunci layar HP (pola, PIN HP, atau sidik jari).
  Future<bool> verifyWithDeviceLock() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Buktikan ini kamu untuk membuat PIN baru',
        options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> deviceHasLock() async {
    try {
      return await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _hashKey);
    await _storage.delete(key: _saltKey);
  }

  String _hash(String pin, String salt) {
    // Diulang berkali-kali supaya PIN lebih sulit ditebak paksa.
    List<int> bytes = utf8.encode('$salt:$pin');
    for (var i = 0; i < 10000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Encode(bytes);
  }

  String _randomSalt() {
    final rnd = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
  }
}
