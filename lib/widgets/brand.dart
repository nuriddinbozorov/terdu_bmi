import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Logotip: tomchi shakli, ichida pastga tushib borayotgan suv sathi va to'lqin.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 30, this.light = false});

  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * 0.8, size), painter: _DropPainter(light));
}

class _DropPainter extends CustomPainter {
  _DropPainter(this.light);

  final bool light;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final drop = Path()
      ..moveTo(w / 2, 0)
      ..cubicTo(w * 0.62, h * 0.22, w, h * 0.46, w, h * 0.66)
      ..arcToPoint(Offset(0, h * 0.66), radius: Radius.circular(w / 2), clockwise: true)
      ..cubicTo(0, h * 0.46, w * 0.38, h * 0.22, w / 2, 0)
      ..close();
    final outline = light ? Colors.white : Palette.ink;
    canvas.drawPath(drop, Paint()..color = light ? Colors.white12 : Palette.waterLight);
    canvas.save();
    canvas.clipPath(drop);
    // suv sathi to'lqini (yarmidan pastda — tanqislik ramzi)
    final wave = Path()..moveTo(0, h * 0.62);
    for (var x = 0.0; x <= w; x += 1) {
      wave.lineTo(x, h * 0.62 + math.sin(x / w * 2 * math.pi) * h * 0.04);
    }
    wave
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = light ? Palette.sky : Palette.water);
    canvas.restore();
    canvas.drawPath(
        drop,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6);
  }

  @override
  bool shouldRepaint(_DropPainter old) => old.light != light;
}

/// Hero bloki fonidagi ingichka "relyef chiziqlari" (topografik xarita uslubida).
class ContourBackground extends StatelessWidget {
  const ContourBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ContourPainter(), child: child);
}

class _ContourPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = Palette.ink);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.045);
    for (var k = 0; k < 18; k++) {
      final path = Path();
      final base = s.height * (k / 14) - 40;
      for (var x = 0.0; x <= s.width + 10; x += 8) {
        final y = base +
            math.sin(x / 210 + k * 0.7) * 22 +
            math.sin(x / 83 + k * 1.3) * 7;
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_ContourPainter old) => false;
}
