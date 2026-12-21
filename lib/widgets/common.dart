import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import 'brand.dart';
import 'icons.dart';

/// Asosiy karta: oq fon, katta radius, yumshoq soya.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = Palette.surface,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Palette.line.withValues(alpha: 0.7)),
      boxShadow: Palette.shadow,
    ),
    child: child,
  );
}

/// Kichik bosh harfli izoh ("eyebrow") — bo'lim ustidagi yorliq.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: color ?? Palette.water, fontWeight: FontWeight.w800),
  );
}

/// Bo'lim sarlavhasi: ikonka + yorliq + sarlavha + izoh.
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
    this.iconColor = Palette.water,
  });

  final String? eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Duo? icon;

  /// Ikonka plitkasi rangi.
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (icon != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: IconTile(icon!, size: 44, color: iconColor),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Eyebrow(eyebrow!),
                  const SizedBox(height: 4),
                ],
                Text(title, style: t.headlineSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: t.bodySmall),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class LevelBadge extends StatelessWidget {
  const LevelBadge(this.level, {super.key, this.onDark = false});

  final DeficitLevel level;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = levelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: onDark ? c : c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: onDark ? Colors.white : c,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              levelLabel(level),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: onDark ? Colors.white : c,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Katta raqam + izoh.
class StatBlock extends StatelessWidget {
  const StatBlock({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.note,
    this.color,
    this.onDark = false,
    this.width = 180,
  });

  final String label, value;
  final String? unit, note;
  final Color? color;
  final bool onDark;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white : Palette.ink;
    final sub = onDark ? Colors.white70 : Palette.muted;
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatLabel(label.toUpperCase(), color: sub),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontFamily: serif,
                    fontSize: 34,
                    height: 1,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w800,
                    color: color ?? fg,
                  ),
                ),
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: sub,
                    ),
                  ),
              ],
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              style: TextStyle(fontSize: 12, color: sub, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mini grafik: so'nggi oylar STI-12, nol chizig'i va oxirgi nuqta.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, this.height = 34, this.color});

  final List<double> values;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: _SparkPainter(values, color ?? Palette.ink),
      size: Size.infinite,
    ),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color);

  final List<double> v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final lo = math.min(-1.6, v.reduce(math.min)),
        hi = math.max(1.0, v.reduce(math.max));
    double y(double x) => size.height - (x - lo) / (hi - lo) * size.height;
    final dx = size.width / (v.length - 1);
    // tanqislik zonasi (STI ≤ −1)
    canvas.drawRect(
      Rect.fromLTRB(0, y(-1), size.width, size.height),
      Paint()..color = Palette.ochre.withValues(alpha: 0.10),
    );
    canvas.drawLine(
      Offset(0, y(0)),
      Offset(size.width, y(0)),
      Paint()
        ..color = Palette.line
        ..strokeWidth = 1,
    );
    final p = Path()..moveTo(0, y(v.first));
    for (var i = 1; i < v.length; i++) {
      p.lineTo(i * dx, y(v[i]));
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(size.width, y(v.last)),
      3,
      Paint()..color = stiColor(v.last),
    );
    canvas.drawCircle(
      Offset(size.width, y(v.last)),
      3,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.v != v;
}

/// STI-12 rang shkalasi izohi.
class StiLegend extends StatelessWidget {
  const StiLegend({super.key, this.onDark = false, this.width = 260});

  final bool onDark;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = onDark ? Colors.white70 : Palette.muted;
    final style = TextStyle(fontSize: 11, color: c, fontFeatures: tabular);
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(
                colors: [
                  for (var i = 0; i <= 20; i++) stiColor(-2.5 + i * 0.25),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  t('−2,5 quruq', '−2,5 сухо', '−2.5 dry'),
                  style: style,
                  maxLines: 1,
                ),
              ),
              Text(
                t("0 me'yor", '0 норма', '0 normal'),
                style: style,
                maxLines: 1,
              ),
              Expanded(
                child: Text(
                  t('nam +2,5', 'влажно +2,5', 'wet +2.5'),
                  style: style,
                  maxLines: 1,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LegendItem extends StatelessWidget {
  const LegendItem({
    super.key,
    required this.color,
    required this.label,
    this.line = false,
  });

  final Color color;
  final String label;
  final bool line;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: line ? 18 : 10,
        height: line ? 2.5 : 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(line ? 0 : 2),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: Palette.muted),
        ),
      ),
    ],
  );
}

/// Grafik konteyneri: kenglikka mos balandlik, keng ekranda [maxHeight] dan oshmaydi.
class ChartBox extends StatelessWidget {
  const ChartBox({
    super.key,
    required this.aspectRatio,
    required this.child,
    this.maxHeight = 320,
  });

  final double aspectRatio, maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => SizedBox(
      height: math.min(maxHeight, c.maxWidth / aspectRatio),
      child: child,
    ),
  );
}

/// Markaziy ustun: keng ekranda kontent [maxWidth] dan oshmaydi.
class Centered extends StatelessWidget {
  const Centered({
    super.key,
    required this.child,
    this.maxWidth = 1180,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(padding: padding, child: child),
    ),
  );
}

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;

/// Ma'lumot manbasi va litsenziyasi uchun pastki izoh.
class SourceNote extends StatelessWidget {
  const SourceNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, color: Palette.muted),
    ),
  );
}

/// Sahifa oxiridagi to'q rangli pastki qism: loyiha, manbalar va yangilanish.
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key, required this.sources});

  final String sources;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    const head = TextStyle(
      color: Colors.white38,
      fontSize: 10.5,
      letterSpacing: 1.3,
      fontWeight: FontWeight.w800,
    );
    const body = TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.55);
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogo(size: 34),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                t(
                  'Suv tanqisligi monitoringi',
                  'Мониторинг дефицита воды',
                  'Water scarcity monitoring',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          t(
            "O'zbekistonning 14 hududi bo'yicha 12 oylik suv tanqisligi indeksi (STI-12) "
                "monitoringi va mashinali o'qitish (Random Forest) asosidagi 6 oylik prognoz.",
            'Мониторинг 12-месячного индекса дефицита воды (STI-12) по 14 регионам '
                'Узбекистана и 6-месячный прогноз на основе машинного обучения (Random Forest).',
            'Monitoring of the 12-month water scarcity index (STI-12) across 14 regions of '
                'Uzbekistan and a 6-month forecast based on machine learning (Random Forest).',
          ),
          style: body,
        ),
      ],
    );
    final src = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t("MA'LUMOT MANBALARI", 'ИСТОЧНИКИ ДАННЫХ', 'DATA SOURCES'),
          style: head,
        ),
        const SizedBox(height: 10),
        Text(sources, style: body),
      ],
    );
    final upd = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t('YANGILANISH', 'ОБНОВЛЕНИЕ', 'UPDATES'), style: head),
        const SizedBox(height: 10),
        Text(
          t(
            "Iqlim ma'lumotlari va model har oy avtomatik qayta hisoblanadi. "
                "Ob-havo — har safar sahifa ochilganda.",
            'Климатические данные и модель автоматически пересчитываются каждый месяц. '
                'Погода — при каждом открытии страницы.',
            'Climate data and the model are recalculated automatically every month. '
                'Weather is refreshed each time the page is opened.',
          ),
          style: body,
        ),
      ],
    );
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.ink, Color(0xFF041420)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(0, 36, 0, 28),
      child: Centered(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: about),
                  const SizedBox(width: 40),
                  Expanded(flex: 5, child: src),
                  const SizedBox(width: 40),
                  Expanded(flex: 4, child: upd),
                ],
              )
            else ...[
              about,
              const SizedBox(height: 24),
              src,
              const SizedBox(height: 24),
              upd,
            ],
            const SizedBox(height: 28),
            Container(height: 1, color: Colors.white10),
            const SizedBox(height: 14),
            Text(
              t(
                'Ochiq ilmiy ma\'lumotlar asosida · Barcha manbalar bepul va ochiq',
                'На основе открытых научных данных · Все источники бесплатны и открыты',
                'Based on open scientific data · All sources are free and open',
              ),
              style: const TextStyle(color: Colors.white38, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// Karta sarlavhasi. Bitta uzun so'z (masalan, "TANQISLIKDA") tor kartada
/// harflarga bo'linib ketmasligi uchun kichraytiriladi; bir necha so'z
/// esa odatdagidek keyingi qatorga o'tadi.
class _StatLabel extends StatelessWidget {
  const _StatLabel(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: text.contains(' ') ? null : 1,
      style: TextStyle(
        fontSize: 10.5,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
    if (text.contains(' ')) return label;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: label,
    );
  }
}
