import 'package:flutter/material.dart';

import 'app_state.dart';
import 'data/app_settings.dart';
import 'data/auth_service.dart';
import 'data/notification_service.dart';
import 'data/sync.dart';
import 'screens/forgot_pin_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  await NotificationService.instance.init();
  runApp(const IngatanKeduaApp());
}

class IngatanKeduaApp extends StatefulWidget {
  const IngatanKeduaApp({super.key});

  @override
  State<IngatanKeduaApp> createState() => _IngatanKeduaAppState();
}

class _IngatanKeduaAppState extends State<IngatanKeduaApp> with WidgetsBindingObserver {
  final _navKey = GlobalKey<NavigatorState>();
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _decideStart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _decideStart() async {
    final s = AppSettings.instance;
    final hasPin = await AuthService.instance.hasPin();
    if (!s.onboarded) {
      AppState.stage.value = AppStage.onboarding;
    } else if (!hasPin) {
      AppState.stage.value = AppStage.createPin;
    } else {
      AppState.stage.value = AppStage.locked;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed && _pausedAt != null) {
      final away = DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      if (AppState.stage.value == AppStage.unlocked &&
          away.inSeconds >= AppSettings.instance.autoLockSeconds) {
        // Tutup semua layar yang terbuka, lalu kunci.
        _navKey.currentState?.popUntil((r) => r.isFirst);
        AppState.lock();
      }
    }
  }

  void _onUnlocked() {
    AppState.stage.value = AppStage.unlocked;
    // Tugas latar: jadwalkan ulang pengingat & cadangan otomatis.
    syncAfterChange();
    maybeAutoBackup();
  }

  Future<void> _onPinCreated() async {
    await AppSettings.instance.setOnboarded(true);
    final nick = AppSettings.instance.nickname;
    AppState.pendingWelcome = 'Selamat datang${nick.isEmpty ? '' : ', $nick'}!';
    await NotificationService.instance.requestPermission();
    _onUnlocked();
  }

  Future<void> _onForgot() async {
    final result = await _navKey.currentState?.push<ForgotResult>(
      MaterialPageRoute(builder: (_) => const ForgotPinScreen()),
    );
    if (result != null) AppState.stage.value = AppStage.createPin;
  }

  Widget _screenFor(AppStage stage) => switch (stage) {
        AppStage.loading => const Scaffold(
            backgroundColor: Glass.bg, body: Center(child: CircularProgressIndicator())),
        AppStage.onboarding => OnboardingScreen(
            onDone: () => AppState.stage.value = AppStage.createPin),
        AppStage.createPin => LockScreen(
            key: const ValueKey('create'), mode: LockMode.create, onDone: _onPinCreated),
        AppStage.locked => LockScreen(
            key: const ValueKey('unlock'),
            mode: LockMode.unlock,
            onDone: _onUnlocked,
            onForgot: _onForgot),
        AppStage.unlocked => const HomeScreen(),
      };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ingatan Kedua',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navKey,
      theme: Glass.theme(),
      darkTheme: Glass.theme(),
      themeMode: ThemeMode.dark,
      home: ValueListenableBuilder<AppStage>(
        valueListenable: AppState.stage,
        builder: (_, stage, __) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _screenFor(stage),
        ),
      ),
    );
  }
}
