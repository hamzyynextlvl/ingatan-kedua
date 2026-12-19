import 'package:flutter/foundation.dart';

/// Tahap aplikasi, dari pengguna baru sampai terbuka.
enum AppStage { loading, onboarding, createPin, locked, unlocked }

class AppState {
  AppState._();

  static final stage = ValueNotifier<AppStage>(AppStage.loading);

  /// Pesan sambutan setelah PIN dibuat (ditampilkan sekali di beranda).
  static String? pendingWelcome;

  static void lock() => stage.value = AppStage.locked;
}
