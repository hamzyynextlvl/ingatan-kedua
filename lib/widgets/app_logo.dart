import 'package:flutter/material.dart';

import '../theme/glass.dart';

/// Logo Ingatan Kedua (pilihan A, "Dua lapis"), digambar langsung
/// supaya tajam di semua ukuran. Desainnya berbasis kanvas 200 x 200.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo Ingatan Kedua',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200);
    const full = Rect.fromLTWH(0, 0, 200, 200);
    final outer = RRect.fromRectAndRadius(full, const Radius.circular(46));
    canvas.clipRRect(outer);

    canvas.drawRect(full, Paint()..color = Glass.bg);
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.56, -0.64),
          radius: 0.72,
          colors: [Glass.teal.withValues(alpha: 0.95), Glass.teal.withValues(alpha: 0)],
        ).createShader(full),
    );
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.76, 0.84),
          radius: 0.68,
          colors: [Glass.coral.withValues(alpha: 0.8), Glass.coral.withValues(alpha: 0)],
        ).createShader(full),
    );

    // Kartu belakang (miring)
    canvas.save();
    canvas.translate(91, 98);
    canvas.rotate(-10 * 3.1415926535 / 180);
    canvas.translate(-91, -98);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 42, 94, 112), const Radius.circular(24)),
      Paint()..color = Glass.teal.withValues(alpha: 0.92),
    );
    canvas.restore();

    // Kartu kaca depan
    final front = RRect.fromRectAndRadius(
        const Rect.fromLTWH(64, 58, 94, 112), const Radius.circular(24));
    canvas.drawRRect(front, Paint()..color = Colors.white.withValues(alpha: 0.17));
    canvas.drawRRect(
      front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white.withValues(alpha: 0.75),
    );

    final line = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(84, 60), const Offset(138, 60),
        line..strokeWidth = 2..color = Colors.white.withValues(alpha: 0.95));
    final thick = Paint()
      ..color = Colors.white
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(86, 100), const Offset(136, 100), thick);
    canvas.drawLine(const Offset(86, 121), const Offset(118, 121), thick);
    canvas.drawCircle(const Offset(136, 147), 8.5, Paint()..color = Glass.coralTint);

    // Tepi tipis
    canvas.drawRRect(
      outer.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.18),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo kecil + tulisan "Ingatan Kedua".
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, this.logoSize = 30, this.fontSize = 15});

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: logoSize),
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'Ingatan '),
            TextSpan(text: 'Kedua', style: TextStyle(color: Glass.tealTint)),
          ]),
          style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: Colors.white),
        ),
      ],
    );
  }
}
