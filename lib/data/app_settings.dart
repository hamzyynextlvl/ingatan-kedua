import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan & profil pengguna. Semuanya hanya disimpan di HP ini.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  static const _screenChannel = MethodChannel('ingatan_kedua/screen');

  late SharedPreferences _prefs;

  bool onboarded = false;

  // Profil
  String nickname = '';
  int avatarColor = 0xFFC2577F;
  String? avatarPath;
  bool greetOn = true;

  // Keamanan
  bool biometricOn = true;
  bool secureScreen = true;
  int autoLockSeconds = 60;

  // Notifikasi
  bool notifOn = true;
  int notifHour = 8;

  // Cadangan
  bool backupOn = false;
  bool autoBackup = true;
  DateTime? lastBackupAt;

  static const autoLockOptions = [0, 60, 300];
  static const notifHourOptions = [7, 8, 19];

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    onboarded = _prefs.getBool('onboarded') ?? false;
    nickname = _prefs.getString('nickname') ?? '';
    avatarColor = _prefs.getInt('avatarColor') ?? avatarColor;
    avatarPath = _prefs.getString('avatarPath');
    greetOn = _prefs.getBool('greetOn') ?? true;
    biometricOn = _prefs.getBool('biometricOn') ?? true;
    secureScreen = _prefs.getBool('secureScreen') ?? true;
    autoLockSeconds = _prefs.getInt('autoLockSeconds') ?? 60;
    notifOn = _prefs.getBool('notifOn') ?? true;
    notifHour = _prefs.getInt('notifHour') ?? 8;
    backupOn = _prefs.getBool('backupOn') ?? false;
    autoBackup = _prefs.getBool('autoBackup') ?? true;
    final last = _prefs.getInt('lastBackupAt');
    lastBackupAt = last == null ? null : DateTime.fromMillisecondsSinceEpoch(last);
    await applySecureScreen();
  }

  Future<void> _set(String key, Object? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else if (value is bool) {
      await _prefs.setBool(key, value);
    } else if (value is int) {
      await _prefs.setInt(key, value);
    } else if (value is String) {
      await _prefs.setString(key, value);
    }
    notifyListeners();
  }

  Future<void> setOnboarded(bool v) { onboarded = v; return _set('onboarded', v); }
  Future<void> setNickname(String v) { nickname = v.trim(); return _set('nickname', nickname); }
  Future<void> setAvatarColor(int v) { avatarColor = v; return _set('avatarColor', v); }
  Future<void> setAvatarPath(String? v) { avatarPath = v; return _set('avatarPath', v); }
  Future<void> setGreetOn(bool v) { greetOn = v; return _set('greetOn', v); }
  Future<void> setBiometricOn(bool v) { biometricOn = v; return _set('biometricOn', v); }
  Future<void> setAutoLockSeconds(int v) { autoLockSeconds = v; return _set('autoLockSeconds', v); }
  Future<void> setNotifOn(bool v) { notifOn = v; return _set('notifOn', v); }
  Future<void> setNotifHour(int v) { notifHour = v; return _set('notifHour', v); }
  Future<void> setBackupOn(bool v) { backupOn = v; return _set('backupOn', v); }
  Future<void> setAutoBackup(bool v) { autoBackup = v; return _set('autoBackup', v); }

  Future<void> setLastBackupAt(DateTime? v) {
    lastBackupAt = v;
    return _set('lastBackupAt', v?.millisecondsSinceEpoch);
  }

  Future<void> setSecureScreen(bool v) async {
    secureScreen = v;
    await _set('secureScreen', v);
    await applySecureScreen();
  }

  /// Blokir screenshot lewat kode Android di MainActivity (lihat README).
  Future<void> applySecureScreen() async {
    try {
      await _screenChannel.invokeMethod('setSecure', secureScreen);
    } catch (_) {
      // iOS / belum dipasang: abaikan.
    }
  }

  String get autoLockLabel => switch (autoLockSeconds) {
        0 => 'Langsung',
        60 => 'Setelah 1 menit',
        _ => 'Setelah ${autoLockSeconds ~/ 60} menit',
      };

  String get notifHourLabel => '${notifHour.toString().padLeft(2, '0')}.00';

  /// Hapus semua pengaturan (dipakai saat reset karena lupa PIN).
  Future<void> clearAll() async {
    await _prefs.clear();
    await load();
    notifyListeners();
  }

  Map<String, Object?> exportProfile() => {
        'nickname': nickname,
        'avatarColor': avatarColor,
        'greetOn': greetOn,
        'notifOn': notifOn,
        'notifHour': notifHour,
      };

  Future<void> importProfile(Map<String, dynamic> p) async {
    await setNickname((p['nickname'] as String?) ?? '');
    await setAvatarColor((p['avatarColor'] as int?) ?? avatarColor);
    await setGreetOn((p['greetOn'] as bool?) ?? true);
    await setNotifOn((p['notifOn'] as bool?) ?? true);
    await setNotifHour((p['notifHour'] as int?) ?? 8);
  }
}
