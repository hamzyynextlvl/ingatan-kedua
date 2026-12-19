import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_settings.dart';
import '../data/auth_service.dart';
import '../theme/glass.dart';
import '../widgets/app_logo.dart';

enum LockMode { create, unlock }

/// Layar kunci: membuat PIN baru (2x) atau membuka aplikasi.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.mode,
    required this.onDone,
    this.onForgot,
  });

  final LockMode mode;
  final VoidCallback onDone;
  final VoidCallback? onForgot;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

enum _Step { create, confirm, unlock }

class _LockScreenState extends State<LockScreen> {
  static const _pinLength = 6;
  final _auth = AuthService.instance;

  late _Step _step;
  String _input = '';
  String _firstPin = '';
  String? _error;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _step = widget.mode == LockMode.create ? _Step.create : _Step.unlock;
    if (_step == _Step.unlock) _initBiometric();
  }

  Future<void> _initBiometric() async {
    if (!AppSettings.instance.biometricOn) return;
    final ok = await _auth.canUseBiometric();
    if (!mounted) return;
    setState(() => _biometricAvailable = ok);
    if (ok) _tryBiometric();
  }

  Future<void> _tryBiometric() async {
    if (await _auth.unlockWithBiometric()) widget.onDone();
  }

  void _press(String digit) {
    if (_input.length >= _pinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _input += digit;
      _error = null;
    });
    if (_input.length == _pinLength) _submit();
  }

  void _backspace() {
    if (_input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  Future<void> _submit() async {
    final pin = _input;
    switch (_step) {
      case _Step.create:
        setState(() {
          _firstPin = pin;
          _input = '';
          _step = _Step.confirm;
        });
      case _Step.confirm:
        if (pin == _firstPin) {
          await _auth.setPin(pin);
          widget.onDone();
        } else {
          setState(() {
            _error = 'PIN tidak sama, ulangi dari awal';
            _input = '';
            _firstPin = '';
            _step = _Step.create;
          });
        }
      case _Step.unlock:
        if (await _auth.checkPin(pin)) {
          widget.onDone();
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _error = 'PIN salah, coba lagi';
            _input = '';
          });
        }
    }
  }

  (String, String, String) get _texts => switch (_step) {
        _Step.create => ('Buat PIN', 'Pilih 6 angka yang mudah kamu ingat', 'Hindari tanggal lahir atau 123456'),
        _Step.confirm => ('Ulangi PIN', 'Masukkan 6 angka yang sama sekali lagi', ''),
        _Step.unlock => ('Ingatan Kedua', 'Masukkan PIN 6 angka', ''),
      };

  @override
  Widget build(BuildContext context) {
    final (title, sub, hint) = _texts;
    return GlassScaffold(
      showAppBar: false,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 48, 32, 24),
                child: Column(
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(boxShadow: [
                        BoxShadow(color: Color(0x73000000), blurRadius: 26, offset: Offset(0, 14)),
                      ], borderRadius: BorderRadius.all(Radius.circular(20))),
                      child: AppLogo(size: 88),
                    ),
                    const SizedBox(height: 20),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                    const SizedBox(height: 6),
                    Text(sub, style: TextStyle(fontSize: 15, color: Glass.white(0.78))),
                    const SizedBox(height: 26),
                    Semantics(
                      label: '${_input.length} dari $_pinLength angka terisi',
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pinLength, (i) {
                          final filled = i < _input.length;
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 7),
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled ? Colors.white : Colors.transparent,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                          );
                        }),
                      ),
                    ),
                    SizedBox(
                      height: 40,
                      child: Center(
                        child: Text(
                          _error ?? hint,
                          style: TextStyle(
                              fontSize: 13,
                              color: _error != null ? Glass.coralTint : Glass.white(0.72)),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _Keypad(
                      onDigit: _press,
                      onBackspace: _backspace,
                      onBiometric: _step == _Step.unlock && _biometricAvailable
                          ? _tryBiometric
                          : null,
                    ),
                    SizedBox(
                      height: 52,
                      child: _step == _Step.unlock && widget.onForgot != null
                          ? TextButton(
                              onPressed: widget.onForgot,
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              child: const Text('Lupa PIN?',
                                  style: TextStyle(
                                      decoration: TextDecoration.underline,
                                      fontWeight: FontWeight.w600)),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    Widget slot(Widget child) =>
        Padding(padding: const EdgeInsets.all(7), child: SizedBox(width: 76, height: 76, child: child));

    Widget digit(String d) => slot(GlassCard(
          radius: 38,
          padding: EdgeInsets.zero,
          onTap: () => onDigit(d),
          child: Center(
            child: Text(d,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500)),
          ),
        ));

    Widget icon(IconData i, String label, VoidCallback? onTap) => slot(onTap == null
        ? const SizedBox()
        : IconButton(
            tooltip: label,
            onPressed: onTap,
            icon: Icon(i, size: 30, color: Colors.white),
          ));

    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: row.map(digit).toList()),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon(Icons.fingerprint_rounded, 'Buka dengan sidik jari', onBiometric),
            digit('0'),
            icon(Icons.backspace_outlined, 'Hapus angka', onBackspace),
          ],
        ),
      ],
    );
  }
}
