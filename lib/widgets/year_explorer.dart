import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/analytics.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import 'common.dart';
import 'icons.dart';

/// Vaqt mashinasi uchun yil(lar)ni qo'lda kiritish: bitta yil yoki oraliq (1995 – 2000).
class YearRangeInput extends StatefulWidget {
  const YearRangeInput({
    super.key,
    required this.from,
    required this.to,
    required this.minYear,
    required this.maxYear,
    required this.onSubmit,
  });

  /// Hozir ko'rsatilayotgan oraliq (maydonlar shu bilan to'ldiriladi).
  final int from, to;
  final int minYear, maxYear;
  final void Function(int from, int to) onSubmit;

  @override
  State<YearRangeInput> createState() => _YearRangeInputState();
}

class _YearRangeInputState extends State<YearRangeInput> {
  late final _from = TextEditingController(text: '${widget.from}');
  late final _to = TextEditingController(text: _toText(widget));
  final _fromFocus = FocusNode(), _toFocus = FocusNode();
  String? _error;

  static String _toText(YearRangeInput w) => w.to == w.from ? '' : '${w.to}';

  @override
  void didUpdateWidget(YearRangeInput old) {
    super.didUpdateWidget(old);
    // Vaqt shkalasi surilganda maydonlar ham yangilanadi (yozib turilmagan bo'lsa)
    if (_fromFocus.hasFocus || _toFocus.hasFocus) return;
    if (old.from != widget.from || old.to != widget.to) {
      _from.text = '${widget.from}';
      _to.text = _toText(widget);
    }
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  void _submit() {
    final a = int.tryParse(_from.text.trim());
    final bText = _to.text.trim();
    final b = bText.isEmpty ? a : int.tryParse(bText);
    final min = widget.minYear, max = widget.maxYear;
    String? err;
    if (a == null || b == null) {
      err = t(
        'Yilni to\'rt xonali son bilan kiriting',
        'Введите год четырёхзначным числом',
        'Enter the year as a four-digit number',
      );
    } else if (a < min || a > max || b < min || b > max) {
      err = t(
        'Ma\'lumot $min–$max yillar uchun mavjud',
        'Данные доступны за $min–$max гг.',
        'Data is available for $min–$max',
      );
    }
    setState(() => _error = err);
    if (err != null) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(math.min(a!, b!), math.max(a, b));
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, FocusNode f, String hint) => SizedBox(
      width: 74,
      height: 40,
      child: TextField(
        controller: c,
        focusNode: f,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        onSubmitted: (_) => _submit(),
        textAlign: TextAlign.center,
        cursorColor: Palette.sky,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          fontFeatures: tabular,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.08),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Palette.sky, width: 1.4),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t(
            'YIL YOKI ORALIQNI KIRITING',
            'ВВЕДИТЕ ГОД ИЛИ ПЕРИОД',
            'ENTER A YEAR OR RANGE',
          ),
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10.5,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            field(_from, _fromFocus, t('yil', 'год', 'year')),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text('–', style: TextStyle(color: Colors.white54)),
            ),
            field(_to, _toFocus, t('gacha', 'по', 'to')),
            const SizedBox(width: 8),
            SizedBox(
              height: 40,
              child: FilledButton(
                key: const Key('year-submit'),
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.sky,
                  foregroundColor: Palette.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: sans,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                child: Text(t("Ko'rsatish", 'Показать', 'Show')),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(
            _error!,
            style: const TextStyle(color: Palette.amber, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// Tanlangan yil(lar) bo'yicha ma'lumot: mamlakat ko'rsatkichlari, yillik yog'in grafigi va
/// hududlar jadvali (yog'in, me'yordan farq, bug'lanish, harorat, STI-12).
class YearsPanel extends StatelessWidget {
  const YearsPanel({
    super.key,
    required this.data,
    required this.from,
    required this.to,
    required this.onPickYear,
    required this.onOpen,
  });

  final AppData data;
  final int from, to;
  final ValueChanged<int> onPickYear;
  final ValueChanged<Region> onOpen;

  @override
  Widget build(BuildContext context) {
    final nat = data.years(from, to);
    final title = from == to
        ? t('$from-yil', '$from год', '$from')
        : t('$from–$to yillar', '$from–$to гг.', '$from–$to');
    final partial = to > data.lastAnnualYear;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final rows = [for (final r in data.regions) (r, r.years(from, to))]
      ..sort((a, b) {
        final x = a.$2.precipAnomaly, y = b.$2.precipAnomaly;
        if (x == null || y == null) return a.$2.sti.compareTo(b.$2.sti);
        return x.compareTo(y);
      });

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.calendar,
            eyebrow: t(
              'Yillar bo\'yicha ma\'lumot',
              'Данные по годам',
              'Data by year',
            ),
            title: title,
            subtitle: from == to
                ? t(
                    "Yillik yog'in, bug'lanish va harorat 1982–2010 yillar me'yori bilan "
                        "solishtirilgan",
                    'Годовые осадки, испаряемость и температура в сравнении с базовым '
                        'периодом 1982–2010',
                    'Annual precipitation, evapotranspiration and temperature compared '
                        'with the 1982–2010 baseline',
                  )
                : t(
                    "${to - from + 1} yil o'rtachasi, 1982–2010 yillar me'yori bilan "
                        "solishtirilgan",
                    'Среднее за период (лет: ${to - from + 1}) в сравнении с базовым '
                        'периодом 1982–2010',
                    '${to - from + 1}-year average compared with the 1982–2010 baseline',
                  ),
          ),
          _Kpis(s: nat),
          if (partial)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                nat.precip == null
                    ? t(
                        "${data.lastYear}-yil hali tugamagan: yillik yog'in yig'indisi "
                            "yo'q, STI-12 esa ${data.meta.dataTo} gacha hisoblangan.",
                        '${data.lastYear} год ещё не закончился: годовой суммы осадков '
                            'нет, а STI-12 рассчитан до ${data.meta.dataTo}.',
                        '${data.lastYear} is not over yet: there is no annual precipitation '
                            'total, and STI-12 is computed up to ${data.meta.dataTo}.',
                      )
                    : t(
                        "${data.lastYear}-yil hali tugamagan — yillik yig'indilar "
                            "${data.lastAnnualYear}-yilgacha olindi.",
                        '${data.lastYear} год ещё не закончился — годовые суммы '
                            'взяты по ${data.lastAnnualYear} год.',
                        '${data.lastYear} is not over yet — annual totals are taken '
                            'up to ${data.lastAnnualYear}.',
                      ),
                style: const TextStyle(fontSize: 12, color: Palette.muted),
              ),
            ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  t(
                    "Mamlakat bo'yicha yillik yog'in, mm",
                    'Годовые осадки по стране, мм',
                    'National annual precipitation, mm',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (wide) ...[
                LegendItem(
                  color: Palette.precip,
                  label: t("me'yordan ko'p", 'выше нормы', 'above normal'),
                ),
                const SizedBox(width: 12),
                LegendItem(
                  color: Palette.ochre,
                  label: t("me'yordan kam", 'ниже нормы', 'below normal'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            t(
              'Ustunni bosing — o\'sha yil xaritada va jadvalda ochiladi',
              'Нажмите на столбец — этот год откроется на карте и в таблице',
              'Click a bar to open that year on the map and in the table',
            ),
            style: const TextStyle(fontSize: 11.5, color: Palette.muted),
          ),
          const SizedBox(height: 10),
          _PrecipBars(
            values: data.nationalAnnualPrecip,
            norm: nat.normPrecip,
            from: from,
            to: to,
            onPick: onPickYear,
          ),
          const SizedBox(height: 22),
          _RegionTable(rows: rows, wide: wide, onOpen: onOpen),
        ],
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.s});

  final YearsSummary s;

  @override
  Widget build(BuildContext context) {
    String pct(double? v) => v == null
        ? ''
        : t(
            "${fmtSigned(v, 0)}% me'yordan",
            '${fmtSigned(v, 0)}% к норме',
            '${fmtSigned(v, 0)}% vs normal',
          );
    final mmYr = t('mm/yil', 'мм/год', 'mm/yr');
    final items = [
      (
        t("Yog'in", 'Осадки', 'Precipitation'),
        s.precip == null ? '—' : fmt(s.precip!, 0),
        mmYr,
        pct(s.precipAnomaly),
        (s.precipAnomaly ?? 0) < 0 ? Palette.terracotta : Palette.water,
      ),
      (
        t("Bug'lanish", 'Испаряемость', 'Evapotranspiration'),
        s.pet == null ? '—' : fmt(s.pet!, 0),
        mmYr,
        pct(s.petAnomaly),
        (s.petAnomaly ?? 0) > 0 ? Palette.terracotta : Palette.water,
      ),
      (
        t('Harorat', 'Температура', 'Temperature'),
        s.t == null ? '—' : fmt(s.t!, 1),
        '°C',
        s.tAnomaly == null
            ? ''
            : t(
                "${fmtSigned(s.tAnomaly!, 1)} °C me'yordan",
                '${fmtSigned(s.tAnomaly!, 1)} °C к норме',
                '${fmtSigned(s.tAnomaly!, 1)} °C vs normal',
              ),
        (s.tAnomaly ?? 0) > 0 ? Palette.terracotta : Palette.water,
      ),
      (
        'STI-12',
        fmt(s.sti),
        '',
        levelLabel(levelFromSti(s.sti)),
        levelColor(levelFromSti(s.sti)),
      ),
      (
        t('Tanqislik oylari', 'Месяцы дефицита', 'Deficit months'),
        fmt(s.deficitShare, 0),
        '%',
        t('STI-12 ≤ −1 bo\'lgan', 'с STI-12 ≤ −1', 'with STI-12 ≤ −1'),
        s.deficitShare > 20 ? Palette.terracotta : Palette.muted,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900
            ? 5
            : c.maxWidth >= 520
            ? 3
            : 2;
        final w = (c.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (k, (label, value, unit, note, color)) in items.indexed)
              Container(
                // oxirgi karta qatorda yolg'iz qolsa — butun kenglikda
                width: k == items.length - 1 && items.length % cols != 0
                    ? c.maxWidth - (items.length % cols - 1) * (w + 10)
                    : w,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: Palette.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Palette.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                        color: Palette.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: value,
                            style: const TextStyle(
                              fontSize: 24,
                              height: 1.1,
                              letterSpacing: -0.6,
                              fontWeight: FontWeight.w800,
                              color: Palette.ink,
                              fontFeatures: tabular,
                            ),
                          ),
                          if (unit.isNotEmpty)
                            TextSpan(
                              text: ' $unit',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Palette.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      note.isEmpty ? ' ' : note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Yillik yog'in ustunlari: me'yordan ko'p — ko'k, kam — olovrang; tanlangan yillar to'q.
class _PrecipBars extends StatelessWidget {
  const _PrecipBars({
    required this.values,
    required this.norm,
    required this.from,
    required this.to,
    required this.onPick,
  });

  final List<(int, double)> values;
  final double norm;
  final int from, to;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      int at(double x) =>
          values[(x / c.maxWidth * values.length).floor().clamp(
                0,
                values.length - 1,
              )]
              .$1;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => onPick(at(d.localPosition.dx)),
          onHorizontalDragUpdate: (d) => onPick(at(d.localPosition.dx)),
          child: CustomPaint(
            size: Size(c.maxWidth, 140),
            painter: _BarsPainter(values, norm, from, to),
          ),
        ),
      );
    },
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.v, this.norm, this.from, this.to)
    : lang = langNotifier.value;

  final List<(int, double)> v;
  final double norm;
  final int from, to;
  final Lang lang;

  @override
  void paint(Canvas canvas, Size s) {
    const labelH = 16.0;
    final h = s.height - labelH;
    final maxV = v.map((e) => e.$2).fold<double>(norm, math.max) * 1.08;
    final dx = s.width / v.length;
    final gap = math.min(3.0, dx * 0.25);
    double y(double val) => h - val / maxV * h;
    for (var i = 0; i < v.length; i++) {
      final (year, val) = v[i];
      final sel = year >= from && year <= to;
      final base = val >= norm ? Palette.precip : Palette.ochre;
      final r = RRect.fromRectAndCorners(
        Rect.fromLTRB(i * dx + gap / 2, y(val), (i + 1) * dx - gap / 2, h),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      );
      canvas.drawRRect(
        r,
        Paint()..color = sel ? base : base.withValues(alpha: 0.28),
      );
      if (sel && from == to) {
        _label(
          canvas,
          fmt(val, 0),
          Offset((i + 0.5) * dx, y(val) - 15),
          Palette.ink,
          bold: true,
        );
      }
    }
    // me'yor chizig'i (uzuq-uzuq)
    final ny = y(norm);
    final p = Paint()
      ..color = Palette.ink.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var x = 0.0; x < s.width; x += 7) {
      canvas.drawLine(Offset(x, ny), Offset(math.min(x + 4, s.width), ny), p);
    }
    _label(
      canvas,
      t(
        "me'yor ${fmt(norm, 0)}",
        'норма ${fmt(norm, 0)}',
        'normal ${fmt(norm, 0)}',
      ),
      Offset(4, ny - 15),
      Palette.ink,
      left: true,
    );
    // yillar
    final step = s.width < 500 ? 10 : 5;
    for (var i = 0; i < v.length; i++) {
      if (v[i].$1 % step != 0) continue;
      _label(
        canvas,
        '${v[i].$1}',
        Offset((i + 0.5) * dx, h + 3),
        Palette.muted,
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    bool bold = false,
    bool left = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10.5,
          color: color,
          fontFamily: sans,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, left ? at : at.translate(-tp.width / 2, 0));
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.from != from || old.to != to || old.v != v || old.lang != lang;
}

class _RegionTable extends StatelessWidget {
  const _RegionTable({
    required this.rows,
    required this.wide,
    required this.onOpen,
  });

  final List<(Region, YearsSummary)> rows;
  final bool wide;
  final ValueChanged<Region> onOpen;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(
      fontSize: 10.5,
      letterSpacing: 0.8,
      color: Palette.muted,
      fontWeight: FontWeight.w800,
    );
    const num = TextStyle(fontSize: 13, fontFeatures: tabular);
    final maxAbs = rows
        .map((e) => (e.$2.precipAnomaly ?? 0).abs())
        .fold<double>(20, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(t('HUDUD', 'РЕГИОН', 'REGION'), style: head),
              ),
              SizedBox(
                width: 62,
                child: Text(
                  t('YOG\'IN', 'ОСАДКИ', 'PRECIP.'),
                  style: head,
                  textAlign: TextAlign.right,
                ),
              ),
              Expanded(
                flex: 5,
                child: Text(
                  wide
                      ? t(
                          "ME'YORGA NISBATAN",
                          'ОТНОСИТЕЛЬНО НОРМЫ',
                          'VS NORMAL',
                        )
                      : t("ME'YORDAN", 'К НОРМЕ', 'VS NORMAL'),
                  style: head,
                  textAlign: TextAlign.center,
                ),
              ),
              if (wide) ...[
                SizedBox(
                  width: 84,
                  child: Text(
                    t("BUG'LANISH", 'ИСПАР.', 'PET'),
                    style: head,
                    textAlign: TextAlign.right,
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: Text(
                    t('HARORAT', 'ТЕМП.', 'TEMP.'),
                    style: head,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
              const SizedBox(
                width: 58,
                child: Text('STI-12', style: head, textAlign: TextAlign.right),
              ),
            ],
          ),
        ),
        for (final (r, s) in rows)
          InkWell(
            onTap: () => onOpen(r),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Palette.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: stiColor(s.sti),
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: Palette.ink.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r.shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 62,
                    child: Text(
                      s.precip == null ? '—' : fmt(s.precip!, 0),
                      textAlign: TextAlign.right,
                      style: num.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: _AnomalyBar(
                        value: s.precipAnomaly,
                        maxAbs: maxAbs,
                      ),
                    ),
                  ),
                  if (wide) ...[
                    SizedBox(
                      width: 84,
                      child: Text(
                        s.pet == null ? '—' : fmt(s.pet!, 0),
                        textAlign: TextAlign.right,
                        style: num,
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Text(
                        s.t == null ? '—' : '${fmt(s.t!, 1)}°',
                        textAlign: TextAlign.right,
                        style: num,
                      ),
                    ),
                  ],
                  SizedBox(
                    width: 58,
                    child: Text(
                      fmt(s.sti),
                      textAlign: TextAlign.right,
                      style: num.copyWith(
                        fontWeight: FontWeight.w800,
                        color: s.sti <= -1 ? Palette.terracotta : Palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(
          wide
              ? t(
                  "Yog'in va bug'lanish — mm/yil, harorat — yillik o'rtacha. Eng quruqdan "
                      "boshlab tartiblangan. Hududni bosing — batafsil.",
                  'Осадки и испаряемость — мм/год, температура — среднегодовая. '
                      'Отсортировано от самого сухого. Нажмите на регион — подробнее.',
                  'Precipitation and PET — mm/yr, temperature — annual mean. Sorted '
                      'from driest. Click a region for details.',
                )
              : t(
                  "Yog'in — mm/yil. Eng quruqdan boshlab. Hududni bosing — batafsil.",
                  'Осадки — мм/год. От самого сухого. Нажмите на регион — подробнее.',
                  'Precipitation — mm/yr. Driest first. Click a region for details.',
                ),
          style: const TextStyle(fontSize: 11, color: Palette.muted),
        ),
      ],
    );
  }
}

/// Me'yordan farq: markazdan chapga (kam, olovrang) yoki o'ngga (ko'p, ko'k) chiziq + %.
class _AnomalyBar extends StatelessWidget {
  const _AnomalyBar({required this.value, required this.maxAbs});

  final double? value;
  final double maxAbs;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null) {
      return const Text(
        '—',
        textAlign: TextAlign.center,
        style: TextStyle(color: Palette.muted),
      );
    }
    final c = v < 0 ? Palette.ochre : Palette.precip;
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, cons) {
              final half = cons.maxWidth / 2;
              final w = (v.abs() / maxAbs).clamp(0.0, 1.0) * half;
              return SizedBox(
                height: 10,
                child: Stack(
                  children: [
                    Positioned(
                      left: half - 0.5,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 1, color: Palette.line),
                    ),
                    Positioned(
                      left: v < 0 ? half - w : half,
                      top: 1.5,
                      bottom: 1.5,
                      child: Container(
                        width: math.max(2, w),
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '${fmtSigned(v, 0)}%',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: tabular,
              color: v < 0 ? Palette.terracotta : Palette.water,
            ),
          ),
        ),
      ],
    );
  }
}
