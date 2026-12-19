import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/analytics.dart';
import '../data/app_state.dart';
import '../data/live_weather.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/brand.dart';
import '../widgets/calendar_heatmap.dart';
import '../widgets/common.dart';
import '../widgets/sti_chart.dart';
import '../widgets/uz_map.dart';
import '../widgets/icons.dart';

class RegionScreen extends StatefulWidget {
  const RegionScreen({super.key, required this.regionId});

  final String regionId;

  @override
  State<RegionScreen> createState() => _RegionScreenState();
}

class _RegionScreenState extends State<RegionScreen> {
  int? _years = 3;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final r = st.data.region(widget.regionId);
    final w = st.live?.byRegion[r.id];
    final wide = isWide(context);

    Widget two(Widget a, Widget b, {int fa = 1, int fb = 1}) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: fa, child: a),
              const SizedBox(width: 20),
              Expanded(flex: fb, child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 20), b],
          );

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Hero(region: r, weather: w),
          const SizedBox(height: 24),
          Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(
                        icon: Ico.chart,
                        eyebrow: 'Tarix va prognoz',
                        title: 'STI-12 dinamikasi',
                        subtitle:
                            "Prognoz — Random Forest modeli. Binafsha soya — 10–90% ehtimollik "
                            "oralig'i. Ko'k maydon — me'yordan nam, qizg'ish — quruq davrlar.",
                        trailing: wide ? _rangeButtons() : null,
                      ),
                      if (!wide) ...[
                        _rangeButtons(),
                        const SizedBox(height: 12),
                      ],
                      StiChart(region: r, years: _years),
                      const SizedBox(height: 10),
                      const Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        children: [
                          LegendItem(
                            color: Palette.ink,
                            label: 'Kuzatuv',
                            line: true,
                          ),
                          LegendItem(
                            color: Palette.forecast,
                            label: 'Prognoz',
                            line: true,
                          ),
                          LegendItem(
                            color: Palette.ochre,
                            label: "O'rtacha tanqislik (−1)",
                            line: true,
                          ),
                          LegendItem(
                            color: Palette.terracotta,
                            label: 'Kuchli tanqislik (−1,5)',
                            line: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                two(
                  _ForecastPanel(region: r),
                  _LiveDaily(weather: w, loading: st.liveLoading),
                  fa: 5,
                  fb: 6,
                ),
                const SizedBox(height: 20),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle(
                        icon: Ico.calendar,
                        eyebrow: "Qurg'oqchilik kalendari",
                        title: '45 yil — bir qarashda',
                        subtitle:
                            "Har bir katakcha — bir oy. Qizg'ish katakchalar ketma-ketligi uzoq "
                            "davom etgan qurg'oqchilik davrlarini ko'rsatadi.",
                      ),
                      CalendarHeatmap(history: r.history),
                      const SizedBox(height: 10),
                      const StiLegend(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                two(
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionTitle(
                          icon: Ico.drop,
                          eyebrow: 'Suv balansi tarkibi',
                          title: "Yog'in va bug'lanish",
                          subtitle: "Oxirgi 20 yil, mm/yil. Bug'lanish — Tornthveyt usulida.",
                        ),
                        AnnualChart(region: r),
                        const SizedBox(height: 8),
                        const Wrap(
                          spacing: 16,
                          children: [
                            LegendItem(color: Palette.precip, label: "Yog'in"),
                            LegendItem(
                              color: Palette.evap,
                              label: "Potensial bug'lanish",
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _KeyFacts(region: r),
                  fa: 3,
                  fb: 2,
                ),
                const SizedBox(height: 20),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle(
                        icon: Ico.check,
                        eyebrow: 'Model tekshiruvi',
                        title: "2026-yil: prognoz va haqiqat",
                        subtitle:
                            "Model faqat 2025-yilgacha bo'lgan ma'lumotda o'qitilgan va dekabr "
                            "2025 holatidan 6 oy oldinga prognoz qilgan. Qora chiziq — keyin kelgan "
                            "haqiqiy qiymatlar.",
                      ),
                      RetroChart(region: r),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 16,
                        children: [
                          LegendItem(
                            color: Palette.forecast,
                            label: 'Prognoz',
                            line: true,
                          ),
                          LegendItem(
                            color: Palette.ink,
                            label: 'Haqiqiy 2026',
                            line: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SourceNote(
                  "Manbalar: NASA POWER (MERRA-2); Open-Meteo; geoBoundaries / "
                  "© OpenStreetMap contributors.",
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rangeButtons() => SegmentedButton<int?>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: 3, label: Text('3 yil')),
      ButtonSegment(value: 10, label: Text('10 yil')),
      ButtonSegment(value: null, label: Text('1981–')),
    ],
    selected: {_years},
    onSelectionChanged: (s) => setState(() => _years = s.first),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.region, required this.weather});

  final Region region;
  final RegionWeather? weather;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final r = region;
    final wide = isWide(context);
    final w = weather;

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(
          'Hudud · ${monthYear(r.current.year, r.current.month)} holati',
          color: Palette.sky,
        ),
        const SizedBox(height: 8),
        Text(
          r.name,
          style: TextStyle(
            fontFamily: serif,
            color: Colors.white,
            fontSize: wide ? 40 : 30,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 28,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            StatBlock(
              label: 'STI-12 hozir',
              value: fmt(r.current.sti),
              note: levelLabel(r.level),
              onDark: true,
              width: 140,
            ),
            StatBlock(
              label: '3 oydan keyin',
              value: fmt(r.forecast[2].sti),
              note:
                  '${monthYear(r.forecast[2].year, r.forecast[2].month)} prognozi',
              onDark: true,
              width: 150,
            ),
            if (w != null)
              StatBlock(
                label: 'Hozir havoda',
                value: '${fmt(w.temp, 0)}°',
                note:
                    '${weatherText(w.code)} · namlik ${fmt(w.humidity, 0)}% · '
                    'shamol ${fmt(w.wind, 0)} km/soat',
                onDark: true,
                width: 190,
              ),
          ],
        ),
      ],
    );

    final map = SizedBox(
      height: wide ? 220 : 150,
      child: UzMap(
        geo: st.geo,
        focus: r.id,
        borderColor: Palette.ink,
        colorOf: (id) => id == r.id
            ? stiColor(r.current.sti)
            : Colors.white.withValues(alpha: 0.08),
        selected: r.id,
      ),
    );

    return PhotoHero(
      image: 'assets/images/region.jpg',
      alignment: const Alignment(0.3, 0.4),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 28, top: 8),
          child: Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    icon: const DuoIcon(Ico.arrowLeft, size: 18),
                    label: const Text('Orqaga'),
                  ),
                ),
                const SizedBox(height: 8),
                wide
                    ? Row(
                        children: [
                          Expanded(flex: 3, child: info),
                          const SizedBox(width: 24),
                          Expanded(flex: 2, child: map),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [info, const SizedBox(height: 16), map],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ForecastPanel extends StatelessWidget {
  const _ForecastPanel({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(
      fontSize: 11,
      color: Palette.muted,
      fontWeight: FontWeight.w700,
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Ico.trendDown,
            eyebrow: 'Prognoz',
            title: 'Keyingi 6 oy',
            subtitle: "1–3 oy — ishonchli, 4–6 oy — taxminiy prognoz",
          ),
          const Row(
            children: [
              Expanded(flex: 4, child: Text('OY', style: head)),
              Expanded(
                flex: 2,
                child: Text('STI-12', style: head, textAlign: TextAlign.right),
              ),
              Expanded(
                flex: 4,
                child: Text('ORALIQ', style: head, textAlign: TextAlign.right),
              ),
              SizedBox(width: 14),
              Expanded(flex: 5, child: Text('HOLAT', style: head)),
            ],
          ),
          const SizedBox(height: 6),
          for (final f in region.forecast)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Palette.line)),
              ),
              child: Opacity(
                opacity: f.reliable ? 1 : 0.6,
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        monthYear(f.year, f.month),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        fmt(f.sti),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabular,
                          color: levelColor(f.level),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: Text(
                        '${fmt(f.p10, 1)} … ${fmt(f.p90, 1)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.muted,
                          fontFeatures: tabular,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: LevelBadge(f.level),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Jonli ma'lumot: so'nggi 30 kun va keyingi 7 kunlik yog'in/bug'lanish (Open-Meteo).
class _LiveDaily extends StatelessWidget {
  const _LiveDaily({required this.weather, required this.loading});

  final RegionWeather? weather;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final w = weather;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Ico.rain,
            eyebrow: 'Jonli · Open-Meteo',
            title: "Kunlik yog'in va bug'lanish",
            subtitle: "So'nggi 30 kun va 7 kunlik ob-havo prognozi, mm/kun",
          ),
          if (w == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: loading
                    ? const CircularProgressIndicator(strokeWidth: 2)
                    : const Text(
                        "Jonli ma'lumot mavjud emas (internet ulanishi yo'q)",
                        style: TextStyle(color: Palette.muted),
                      ),
              ),
            )
          else ...[
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _mini(
                  "Yog'in (30 kun)",
                  '${fmt(w.precip30, 0)} mm',
                  Palette.precip,
                ),
                _mini(
                  "Bug'lanish (30 kun)",
                  '${fmt(w.et030, 0)} mm',
                  Palette.evap,
                ),
                _mini(
                  'Balans',
                  '${w.balance30 > 0 ? '+' : ''}${fmt(w.balance30, 0)} mm',
                  w.balance30 < 0 ? Palette.terracotta : Palette.water,
                ),
                _mini(
                  "Yog'in (keyingi 7 kun)",
                  '${fmt(w.precipNext, 0)} mm',
                  Palette.ink,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DailyChart(days: [...w.past, ...w.week], split: w.past.length),
            const SizedBox(height: 8),
            const Wrap(
              spacing: 16,
              children: [
                LegendItem(color: Palette.precip, label: "Yog'in"),
                LegendItem(color: Palette.evap, label: "Bug'lanish (ET0)"),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _mini(String label, String value, Color c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11.5, color: Palette.muted)),
      const SizedBox(height: 2),
      Text(
        value,
        style: TextStyle(
          fontFamily: serif,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: c,
        ),
      ),
    ],
  );
}

class _DailyChart extends StatelessWidget {
  const _DailyChart({required this.days, required this.split});

  final List<DayWeather> days;
  final int split;

  @override
  Widget build(BuildContext context) {
    final maxY = days
        .map((d) => math.max(d.precip, d.et0))
        .fold<double>(2, math.max);
    final step = math.max(1, (maxY / 4).ceil()).toDouble();
    return ChartBox(
      aspectRatio: 2.6,
      maxHeight: 200,
      child: BarChart(
        BarChartData(
          maxY: (maxY / step).ceil() * step,
          borderData: FlBorderData(show: false),
          gridData: grid(interval: step),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(interval: step, reserved: 28),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i == split) return axisLabel('Bugun');
                  if (i % 7 != 0 || (i - split).abs() < 4) {
                    return const SizedBox.shrink();
                  }
                  final d = days[i].date;
                  return axisLabel('${d.day} ${monthShort[d.month - 1]}');
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => Palette.ink,
              getTooltipItem: (g, _, rod, i) {
                final d = days[g.x].date;
                return BarTooltipItem(
                  '${d.day} ${monthNames[d.month - 1]}${g.x >= split ? ' (prognoz)' : ''}\n'
                  '${i == 0 ? "Yog'in" : "Bug'lanish"}: ${fmt(rod.toY, 1)} mm',
                  const TextStyle(color: Colors.white, fontSize: 12),
                );
              },
            ),
          ),
          extraLinesData: ExtraLinesData(
            verticalLines: [
              VerticalLine(
                x: split - 0.5,
                color: Palette.muted,
                strokeWidth: 1,
                dashArray: [3, 3],
              ),
            ],
          ),
          barGroups: [
            for (var i = 0; i < days.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 0.5,
                barRods: [
                  BarChartRodData(
                    toY: days[i].precip,
                    width: 3,
                    color: Palette.precip.withValues(
                      alpha: i >= split ? 0.45 : 1,
                    ),
                  ),
                  BarChartRodData(
                    toY: days[i].et0,
                    width: 3,
                    color: Palette.evap.withValues(
                      alpha: i >= split ? 0.45 : 1,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _KeyFacts extends StatelessWidget {
  const _KeyFacts({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    final r = region;
    final d = r.driest;
    final a = r.deficitShare(1991, 2000), b = r.deficitShare(2016, 2025);
    Widget fact(String label, String value, [String? note]) => Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13)),
                if (note != null)
                  Text(
                    note,
                    style: const TextStyle(fontSize: 11, color: Palette.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontFeatures: tabular,
                color: Palette.ink,
              ),
            ),
          ),
        ],
      ),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Ico.passport,
            eyebrow: "Asosiy ko'rsatkichlar",
            title: 'Hudud pasporti',
          ),
          fact("O'rtacha yillik yog'in", '${fmt(r.meanPrecip, 0)} mm'),
          fact("O'rtacha bug'lanish", '${fmt(r.meanPet, 0)} mm'),
          fact(
            "Bug'lanish / yog'in",
            '${fmt(r.meanPet / r.meanPrecip, 1)} ×',
            "Yog'indan necha baravar ko'p suv bug'lanishi mumkin",
          ),
          fact(
            'Eng quruq oy (1981-yildan)',
            fmt(d.sti),
            monthYear(d.year, d.month),
          ),
          fact('Tanqislik oylari, 1991–2000', '${fmt(a, 0)} %'),
          fact(
            'Tanqislik oylari, 2016–2025',
            '${fmt(b, 0)} %',
            b > a
                ? "O'sish: ${fmt(b - a, 0)} foiz punkt"
                : "Kamayish: ${fmt(a - b, 0)} foiz punkt",
          ),
          fact('Hudud markazi', '${fmt(r.lat, 2)}° N, ${fmt(r.lon, 2)}° E'),
        ],
      ),
    );
  }
}
