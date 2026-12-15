import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import 'icons.dart';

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
      ..arcToPoint(
        Offset(0, h * 0.66),
        radius: Radius.circular(w / 2),
        clockwise: true,
      )
      ..cubicTo(0, h * 0.46, w * 0.38, h * 0.22, w / 2, 0)
      ..close();
    final outline = light ? Colors.white : Palette.ink;
    canvas.drawPath(
      drop,
      Paint()..color = light ? Colors.white12 : Palette.waterLight,
    );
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
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_DropPainter old) => old.light != light;
}

/// Hero bloki fonidagi ingichka "relyef chiziqlari" (topografik xarita uslubida).
class ContourBackground extends StatelessWidget {
  const ContourBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ContourPainter(), child: child);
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
        final y =
            base +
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

/// Ilova logotipi: AI bilan yaratilgan ikonka (to'q fonli yumaloq kvadrat ichida tomchi).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFF05263B),
      borderRadius: BorderRadius.circular(size * 0.28),
      border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
    ),
    child: Padding(
      padding: EdgeInsets.all(size * 0.1),
      child: Image.asset(
        logoAsset,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}

/// Logotip rasmi (256 px, tez yuklanadi). Kirish oynasidan oldin keshlanadi.
const logoAsset = 'assets/images/logo.png';

/// Fotosuratli sarlavha bloki: rasm ustida to'q gradient, ustida kontent.
class PhotoHero extends StatelessWidget {
  const PhotoHero({
    super.key,
    required this.image,
    required this.child,
    this.alignment = Alignment.center,
    this.strength = 1,
  });

  final String image;
  final Widget child;
  final Alignment alignment;

  /// Qoraytirish kuchi (0..1)
  final double strength;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Image.asset(
          image,
          fit: BoxFit.cover,
          alignment: alignment,
          errorBuilder: (_, _, _) => const ColoredBox(color: Palette.ink),
        ),
      ),
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Palette.ink.withValues(alpha: 0.94 * strength),
                Palette.ink.withValues(alpha: 0.78 * strength),
                Palette.ink.withValues(alpha: 0.45 * strength),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Palette.ink.withValues(alpha: 0.55 * strength),
              ],
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

/// Sahifa boshidagi fotosuratli banner: ikonka, yorliq, sarlavha va izoh.
class PageBanner extends StatelessWidget {
  const PageBanner({
    super.key,
    required this.image,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.icon,
    this.alignment = Alignment.center,
    this.trailing,
  });

  final String image, eyebrow, title;
  final String? subtitle;
  final Duo? icon;
  final Alignment alignment;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: PhotoHero(
        image: image,
        alignment: alignment,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            wide ? 32 : 20,
            wide ? 34 : 24,
            wide ? 32 : 20,
            wide ? 30 : 22,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (icon != null) ...[
                          IconTile(icon!, size: 34, color: Palette.water),
                          const SizedBox(width: 12),
                        ],
                        Flexible(
                          child: Text(
                            eyebrow.toUpperCase(),
                            style: const TextStyle(
                              color: Palette.sky,
                              fontSize: 11.5,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: wide ? 34 : 25,
                        height: 1.15,
                        letterSpacing: -0.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 16), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
