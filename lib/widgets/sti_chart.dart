import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import 'common.dart';

/// Grafiklarda STI shkalasi ±3 bilan cheklanadi: quruq hududlarda seryog'in davrlarda
/// indeks juda katta musbat qiymat olishi mumkin.
const stiClip = 3.0;

double clipSti(double v) => v.clamp(-stiClip, stiClip);

const _axis = TextStyle(
  fontSize: 11,
  color: Palette.muted,
  fontFeatures: tabular,
);

ExtraLinesData thresholdLines() => ExtraLinesData(
  horizontalLines: [
    HorizontalLine(
      y: 0,
      color: Palette.muted.withValues(alpha: 0.5),
      strokeWidth: 1,
    ),
    HorizontalLine(
      y: -1,
      color: Palette.ochre,
      strokeWidth: 1,
      dashArray: [5, 4],
    ),
    HorizontalLine(
      y: -1.5,
      color: Palette.terracotta,
      strokeWidth: 1,
      dashArray: [5, 4],
    ),
  ],
);

FlGridData grid({double interval = 1}) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: interval,
  getDrawingHorizontalLine: (_) =>
      const FlLine(color: Color(0x14000000), strokeWidth: 1),
);

AxisTitles leftAxis({
  double interval = 1,
  double reserved = 30,
  String Function(double)? f,
}) => AxisTitles(
  sideTitles: SideTitles(
    showTitles: true,
    reservedSize: reserved,
    interval: interval,
    getTitlesWidget: (v, meta) => v == meta.max && v % interval != 0
        ? const SizedBox.shrink()
        : Text(f?.call(v) ?? fmt(v, 0), style: _axis),
  ),
);

Widget axisLabel(String text) => Padding(
  padding: const EdgeInsets.only(top: 5),
  child: Text(text, style: _axis),
);

LineTouchTooltipData tooltip(
  List<LineTooltipItem?> Function(List<LineBarSpot>) items,
) => LineTouchTooltipData(
  getTooltipColor: (_) => Palette.ink,
  tooltipBorderRadius: BorderRadius.circular(6),
  getTooltipItems: items,
);

LineChartBarData _band(List<FlSpot> s) => LineChartBarData(
  spots: s,
  color: Colors.transparent,
  barWidth: 0,
  dotData: const FlDotData(show: false),
);

(double, double) _yRange(Iterable<double> ys) => (
  math.min(-2.0, ys.reduce(math.min)).floorToDouble(),
  math.max(1.0, ys.reduce(math.max)).ceilToDouble(),
);

String _monthOfX(double x) {
  final y = x.floor();
  final m = ((x - y) * 12).round() + 1;
  return monthYear(m > 12 ? y + 1 : y, m > 12 ? 1 : m);
}

/// STI-12 tarixi + prognoz (10–90% oraliq bilan).
class StiChart extends StatelessWidget {
  const StiChart({super.key, required this.region, required this.years});

  final Region region;
  final int? years;

  @override
  Widget build(BuildContext context) {
    final last = region.history.last;
    final fromX = years == null ? region.history.first.x : last.x - years!;
    final hist = [
      for (final m in region.history)
        if (m.x >= fromX) FlSpot(m.x, clipSti(m.sti)),
    ];
    final start = FlSpot(last.x, clipSti(last.sti));
    final fc = [
      start,
      for (final f in region.forecast) FlSpot(f.x, clipSti(f.sti)),
    ];
    final lo = [
      start,
      for (final f in region.forecast) FlSpot(f.x, clipSti(f.p10)),
    ];
    final hi = [
      start,
      for (final f in region.forecast) FlSpot(f.x, clipSti(f.p90)),
    ];
    final (minY, maxY) = _yRange([...hist, ...lo, ...hi].map((s) => s.y));
    final span = fc.last.x - fromX;
    final xInterval = span > 30 ? 5.0 : (span > 12 ? 2.0 : 1.0);

    return ChartBox(
      aspectRatio: 2.1,
      maxHeight: 330,
      child: LineChart(
        LineChartData(
          minX: fromX,
          maxX: fc.last.x,
          minY: minY,
          maxY: maxY,
          extraLinesData: thresholdLines(),
          gridData: grid(),
          borderData: FlBorderData(show: false),
          rangeAnnotations: RangeAnnotations(
            verticalRangeAnnotations: [
              VerticalRangeAnnotation(
                x1: last.x,
                x2: fc.last.x,
                color: Palette.forecast.withValues(alpha: 0.05),
              ),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: xInterval,
                getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                    ? const SizedBox.shrink()
                    : axisLabel(v.floor().toString()),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: tooltip(
              (spots) => [
                for (final s in spots)
                  s.barIndex <= 1
                      ? LineTooltipItem(
                          '${_monthOfX(s.x)}\n${s.barIndex == 1 ? t('Prognoz', 'Прогноз', 'Forecast') : 'STI-12'}: '
                          '${fmt(s.y)}',
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontFamily: sans,
                          ),
                        )
                      : null,
              ],
            ),
          ),
          betweenBarsData: [
            BetweenBarsData(
              fromIndex: 2,
              toIndex: 3,
              color: Palette.forecast.withValues(alpha: 0.16),
            ),
          ],
          lineBarsData: [
            LineChartBarData(
              spots: hist,
              color: Palette.ink,
              barWidth: 1.8,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                cutOffY: 0,
                applyCutOffY: true,
                color: Palette.water.withValues(alpha: 0.10),
              ),
              aboveBarData: BarAreaData(
                show: true,
                cutOffY: 0,
                applyCutOffY: true,
                color: Palette.terracotta.withValues(alpha: 0.12),
              ),
            ),
            LineChartBarData(
              spots: fc,
              color: Palette.forecast,
              barWidth: 2.2,
              dashArray: [5, 3],
              dotData: FlDotData(
                show: true,
                getDotPainter: (s, _, _, i) => FlDotCirclePainter(
                  radius: i == 0 ? 0 : 3.2,
                  color: Palette.surface,
                  strokeColor: Palette.forecast,
                  strokeWidth: 1.8,
                ),
              ),
            ),
            _band(lo),
            _band(hi),
          ],
        ),
      ),
    );
  }
}

/// Retro-tekshiruv: dekabr 2025 holatidan qilingan prognoz va haqiqiy 2026 qiymatlari.
class RetroChart extends StatelessWidget {
  const RetroChart({super.key, required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    final r = region.retro;
    FlSpot sp(int m, double v) => FlSpot(m.toDouble(), clipSti(v));
    final pred = [for (final p in r) sp(p.month, p.pred)];
    final act = [for (final p in r) sp(p.month, p.actual)];
    final lo = [for (final p in r) sp(p.month, p.p10)];
    final hi = [for (final p in r) sp(p.month, p.p90)];
    final (minY, maxY) = _yRange(
      [...pred, ...act, ...lo, ...hi].map((s) => s.y),
    );

    LineChartBarData line(List<FlSpot> s, Color c, {bool dashed = false}) =>
        LineChartBarData(
          spots: s,
          color: c,
          barWidth: 2,
          dashArray: dashed ? [5, 3] : null,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
              radius: 3.2,
              color: Palette.surface,
              strokeColor: c,
              strokeWidth: 1.8,
            ),
          ),
        );

    return ChartBox(
      aspectRatio: 2.2,
      maxHeight: 260,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: 6,
          minY: minY,
          maxY: maxY,
          extraLinesData: thresholdLines(),
          gridData: grid(),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: tooltip(
              (spots) => [
                for (final s in spots)
                  s.barIndex <= 1
                      ? LineTooltipItem(
                          '${s.barIndex == 0 ? t('Prognoz', 'Прогноз', 'Forecast') : t('Haqiqiy', 'Факт', 'Observed')}: ${fmt(s.y)}',
                          const TextStyle(color: Colors.white, fontSize: 12),
                        )
                      : null,
              ],
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (v, _) => axisLabel(monthShort[v.toInt() - 1]),
              ),
            ),
          ),
          betweenBarsData: [
            BetweenBarsData(
              fromIndex: 2,
              toIndex: 3,
              color: Palette.forecast.withValues(alpha: 0.14),
            ),
          ],
          lineBarsData: [
            line(pred, Palette.forecast, dashed: true),
            line(act, Palette.ink),
            _band(lo),
            _band(hi),
          ],
        ),
      ),
    );
  }
}

/// Yillik yog'in va potensial bug'lanish (ustunli grafik).
class AnnualChart extends StatelessWidget {
  const AnnualChart({super.key, required this.region, this.years = 20});

  final Region region;
  final int years;

  @override
  Widget build(BuildContext context) {
    final a = region.annual.sublist(math.max(0, region.annual.length - years));
    final maxY = a.map((e) => math.max(e.pet, e.precip)).reduce(math.max);
    return ChartBox(
      aspectRatio: 2.4,
      maxHeight: 260,
      child: BarChart(
        BarChartData(
          maxY: (maxY / 250).ceil() * 250,
          borderData: FlBorderData(show: false),
          gridData: grid(interval: 250),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(interval: 250, reserved: 40),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, _) {
                  final y = a[v.toInt()].year;
                  return y % 5 == 0 ? axisLabel('$y') : const SizedBox.shrink();
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => Palette.ink,
              getTooltipItem: (g, _, rod, i) => BarTooltipItem(
                '${a[g.x].year}\n${i == 0 ? t("Yog'in", 'Осадки', 'Precipitation') : t("Bug'lanish", 'Испарение', 'Evapotranspiration')}: '
                '${rod.toY.round()} ${t('mm', 'мм', 'mm')}',
                const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < a.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 2,
                barRods: [
                  BarChartRodData(
                    toY: a[i].precip,
                    color: Palette.precip,
                    width: 6,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(2),
                    ),
                  ),
                  BarChartRodData(
                    toY: a[i].pet,
                    color: Palette.evap,
                    width: 6,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(2),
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

/// Bir nechta hududning STI-12 egri chiziqlarini solishtirish.
const compareColors = [
  Palette.ink,
  Palette.terracotta,
  Palette.water,
  Palette.ochre,
];

class CompareChart extends StatelessWidget {
  const CompareChart({super.key, required this.regions, this.years = 10});

  final List<Region> regions;
  final int years;

  @override
  Widget build(BuildContext context) {
    final last = regions.first.history.last.x;
    final fromX = last - years;
    final bars = [
      for (var i = 0; i < regions.length; i++)
        LineChartBarData(
          spots: [
            for (final m in regions[i].history)
              if (m.x >= fromX) FlSpot(m.x, clipSti(m.sti)),
          ],
          color: compareColors[i % compareColors.length],
          barWidth: 2,
          dotData: const FlDotData(show: false),
        ),
    ];
    final (minY, maxY) = _yRange(bars.expand((b) => b.spots).map((s) => s.y));
    return ChartBox(
      aspectRatio: 2.2,
      maxHeight: 340,
      child: LineChart(
        LineChartData(
          minX: fromX,
          maxX: last,
          minY: minY,
          maxY: maxY,
          extraLinesData: thresholdLines(),
          gridData: grid(),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: years > 12 ? 5 : 2,
                getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                    ? const SizedBox.shrink()
                    : axisLabel(v.floor().toString()),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: tooltip(
              (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${regions[s.barIndex].shortName}: ${fmt(s.y)}',
                    TextStyle(
                      color: s.barIndex == 0
                          ? Colors.white
                          : compareColors[s.barIndex],
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: bars,
        ),
      ),
    );
  }
}
