import 'package:flutter/material.dart';

import '../data/analytics.dart';
import '../theme/palette.dart';

/// "Qurg'oqchilik chiziqlari": har bir oy — mamlakat o'rtacha STI-12 rangidagi ingichka
/// chiziq. Shu bilan birga vaqt slayderi: bosish yoki surish orqali oy tanlanadi.
class StripesTimeline extends StatelessWidget {
  const StripesTimeline({
    super.key,
    required this.values,
    required this.timeline,
    required this.index,
    required this.onChanged,
    this.height = 46,
    this.onDark = true,
    this.range,
  });

  /// Belgilangan oraliq (vaqt shkalasi indekslari), masalan qo'lda kiritilgan yillar.
  final (int, int)? range;

  final List<double> values;
  final List<TimePoint> timeline;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = c.maxWidth;
      int at(double x) =>
          (x / w * values.length).floor().clamp(0, values.length - 1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => onChanged(at(d.localPosition.dx)),
              onHorizontalDragUpdate: (d) => onChanged(at(d.localPosition.dx)),
              child: CustomPaint(
                size: Size(w, height),
                painter: _StripesPainter(values, timeline, index, onDark, range),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 14,
            child: CustomPaint(
              size: Size(w, 14),
              painter: _YearsPainter(
                timeline,
                onDark ? Colors.white60 : Palette.muted,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _StripesPainter extends CustomPainter {
  _StripesPainter(this.v, this.t, this.index, this.onDark, this.range);

  final List<double> v;
  final List<TimePoint> t;
  final int index;
  final bool onDark;
  final (int, int)? range;

  @override
  void paint(Canvas canvas, Size s) {
    final dx = s.width / v.length;
    for (var i = 0; i < v.length; i++) {
      final f = t[i].isForecast;
      final r = Rect.fromLTWH(
        i * dx,
        f ? s.height * 0.18 : 0,
        dx + 0.6,
        f ? s.height * 0.64 : s.height,
      );
      canvas.drawRect(
        r,
        Paint()..color = stiColor(v[i]).withValues(alpha: f ? 0.75 : 1),
      );
    }
    // prognoz qismi chegarasi
    final firstF = t.indexWhere((p) => p.isForecast);
    if (firstF > 0) {
      final x = firstF * dx;
      canvas.drawLine(
        Offset(x, -4),
        Offset(x, s.height + 4),
        Paint()
          ..color = onDark ? Colors.white54 : Palette.muted
          ..strokeWidth = 1,
      );
    }
    // qo'lda tanlangan oraliq: tashqarisi xiralashtiriladi, oraliq ramkaga olinadi
    if (range != null) {
      final a = range!.$1 * dx, b = (range!.$2 + 1) * dx;
      final dim = Paint()
        ..color = (onDark ? Palette.ink : Colors.white).withValues(alpha: 0.55);
      canvas.drawRect(Rect.fromLTRB(0, 0, a, s.height), dim);
      canvas.drawRect(Rect.fromLTRB(b, 0, s.width, s.height), dim);
      canvas.drawRect(
        Rect.fromLTRB(a, -2, b, s.height + 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = onDark ? Colors.white : Palette.ink,
      );
      return;
    }
    // tanlangan oy belgisi
    final x = (index + 0.5) * dx;
    final c = onDark ? Colors.white : Palette.ink;
    canvas.drawLine(
      Offset(x, -6),
      Offset(x, s.height + 6),
      Paint()
        ..color = c
        ..strokeWidth = 2,
    );
    final tri = Path()
      ..moveTo(x - 6, -10)
      ..lineTo(x + 6, -10)
      ..lineTo(x, -3)
      ..close();
    canvas.drawPath(tri, Paint()..color = c);
  }

  @override
  bool shouldRepaint(_StripesPainter old) =>
      old.index != index || old.v != v || old.range != range;
}

class _YearsPainter extends CustomPainter {
  _YearsPainter(this.t, this.color);

  final List<TimePoint> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final dx = s.width / t.length;
    final step = s.width < 500 ? 10 : 5;
    for (var i = 0; i < t.length; i++) {
      if (t[i].month != 1 || t[i].year % step != 0) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: '${t[i].year}',
          style: TextStyle(fontSize: 10.5, color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (i * dx - tp.width / 2).clamp(0.0, s.width - tp.width);
      tp.paint(canvas, Offset(x, 0));
    }
  }

  @override
  bool shouldRepaint(_YearsPainter old) => false;
}
