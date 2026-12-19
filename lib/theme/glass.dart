import 'dart:ui';

import 'package:flutter/material.dart';

/// Warna dan komponen gaya "liquid glass" Ingatan Kedua.
class Glass {
  Glass._();

  static const bg = Color(0xFF0B1324);
  static const teal = Color(0xFF2A9D8F);
  static const tealTint = Color(0xFF8FE6DA);
  static const coral = Color(0xFFE76F51);
  static const coralTint = Color(0xFFFFB9A6);
  static const purple = Color(0xFF6D597A);
  static const indigo = Color(0xFF5B5BD6);
  static const amberTint = Color(0xFFFFD996);
  static const blue = Color(0xFF3A86FF);
  static const blueTint = Color(0xFFB5D0FF);

  static Color white(double a) => Colors.white.withValues(alpha: a);

  /// Teks sekunder di atas kaca gelap (kontras cukup).
  static final muted = white(0.78);

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.dark,
      surface: bg,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: white(0.28)),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white(0.10),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: tealTint, width: 1.5)),
        hintStyle: TextStyle(color: white(0.55)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: teal.withValues(alpha: 0.95),
        contentTextStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? teal : white(0.18)),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: WidgetStatePropertyAll(white(0.3)),
      ),
    );
  }
}

/// Latar gelap dengan cahaya warna, dipakai di semua layar.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  Widget _blob(Color c, double alpha, double size,
      {double? left, double? top, double? right, double? bottom}) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [c.withValues(alpha: alpha), c.withValues(alpha: 0)],
              stops: const [0, 0.68],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Glass.bg)),
        _blob(Glass.teal, 0.85, 460, left: -170, top: -150),
        _blob(Glass.coral, 0.7, 420, right: -190, top: 230),
        _blob(Glass.purple, 0.95, 480, left: -200, bottom: -170),
        _blob(Glass.indigo, 0.6, 300, right: -90, bottom: -60),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Scaffold dengan latar kaca. Body otomatis di dalam SafeArea.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.showAppBar = true,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Glass.bg,
      extendBodyBehindAppBar: true,
      appBar: showAppBar
          ? AppBar(
              title: title == null
                  ? null
                  : Text(title!,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, letterSpacing: -0.3)),
              actions: actions,
            )
          : null,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: GlassBackground(child: SafeArea(child: body)),
    );
  }
}

/// Panel kaca: blur di belakang, putih transparan, tepi bercahaya.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.tint,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? Glass.white(0.28)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: tint ?? Glass.white(0.12),
          shape: shape,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Tombol pil: putih (utama) atau kaca (sekunder).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = true,
    this.height = 48,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final double height;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Glass.bg : (danger ? const Color(0xFFFFC7B8) : Colors.white);
    final bg = primary
        ? Glass.white(0.92)
        : (danger ? Glass.coral.withValues(alpha: 0.18) : Glass.white(0.14));
    return SizedBox(
      height: height,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: fg,
          backgroundColor: bg,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: StadiumBorder(
            side: primary
                ? BorderSide.none
                : BorderSide(
                    color: danger
                        ? Glass.coralTint.withValues(alpha: 0.5)
                        : Glass.white(0.3)),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// Tombol bulat kaca 44 px (kembali, pengaturan, kunci).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 44,
        height: 44,
        child: GlassCard(
          radius: 22,
          padding: EdgeInsets.zero,
          onTap: onPressed,
          child: Center(child: Icon(icon, size: 20, color: Colors.white)),
        ),
      ),
    );
  }
}

/// Judul bagian kecil, huruf kapital.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        children: [
          Text(text.toUpperCase(),
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Glass.white(0.8))),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
