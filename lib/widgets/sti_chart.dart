import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/format.dart';

const historyColor = Color(0xFF1565C0);
const forecastColor = Color(0xFF7B1FA2);

/// Grafikda ko'rsatiladigan STI chegarasi: quruq hududlarda seryog'in davrlarda indeks
/// juda katta musbat qiymat olishi mumkin, shuning uchun shkala ±3 bilan cheklanadi.
const stiClip = 3.0;

double _clip(double v) => v.clamp(-stiClip, stiClip);

/// Tanqislik chegaralari (-1 va -1,5) uchun gorizontal chiziqlar.
ExtraLinesData thresholdLines() => ExtraLinesData(horizontalLines: [
      HorizontalLine(y: 0, color: Colors.grey.withValues(alpha: 0.6), strokeWidth: 1),
      HorizontalLine(
          y: -1, color: levelColor(DeficitLevel.moderate), strokeWidth: 1, dashArray: [6, 4]),
      HorizontalLine(
          y: -1.5, color: levelColor(DeficitLevel.severe), strokeWidth: 1, dashArray: [6, 4]),
    ]);

Widget axisLabel(String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text, style: const TextStyle(fontSize: 11)),
    );

/// Grafik konteyneri: kenglikka mos balandlik, lekin keng ekranda [maxHeight] dan oshmaydi.
class ChartBox extends StatelessWidget {
  const ChartBox({super.key, required this.aspectRatio, required this.child, this.maxHeight = 320});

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

/// STI-12 tarixi + prognoz (10–90% oraliq bilan).
class StiChart extends StatelessWidget {
  const StiChart({super.key, required this.region, required this.years});

  final Region region;

  /// Nechta oxirgi yil ko'rsatiladi (null — hammasi).
  final int? years;

  @override
  Widget build(BuildContext context) {
    final last = region.history.last;
    final fromX = years == null ? region.history.first.x : last.x - years!;
    final hist = [
      for (final m in region.history)
        if (m.x >= fromX) FlSpot(m.x, _clip(m.sti)),
    ];
    // Prognoz chizig'i oxirgi haqiqiy nuqtadan boshlanadi
    final start = FlSpot(last.x, _clip(last.sti));
    final fc = [start, for (final f in region.forecast) FlSpot(f.x, _clip(f.sti))];
    final lo = [start, for (final f in region.forecast) FlSpot(f.x, _clip(f.p10))];
    final hi = [start, for (final f in region.forecast) FlSpot(f.x, _clip(f.p90))];

    final ys = [...hist, ...lo, ...hi].map((s) => s.y);
    final minY = math.min(-2.0, ys.reduce(math.min)).floorToDouble();
    final maxY = math.max(1.0, ys.reduce(math.max)).ceilToDouble();
    final span = fc.last.x - fromX;
    final xInterval = span > 30 ? 5.0 : (span > 12 ? 2.0 : 1.0);

    LineChartBarData band(List<FlSpot> s) => LineChartBarData(
        spots: s, color: Colors.transparent, barWidth: 0, dotData: const FlDotData(show: false));

    return ChartBox(
      aspectRatio: 1.9,
      child: LineChart(
        LineChartData(
          minX: fromX,
          maxX: fc.last.x,
          minY: minY,
          maxY: maxY,
          extraLinesData: thresholdLines(),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 1,
                getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                    style: const TextStyle(fontSize: 11)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: xInterval,
                getTitlesWidget: (v, meta) {
                  if (v == meta.min || v == meta.max) return const SizedBox.shrink();
                  return axisLabel(v.floor().toString());
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => [
                for (final s in spots)
                  s.barIndex == 0 || s.barIndex == 1
                      ? LineTooltipItem(
                          '${monthYear(s.x.floor(), ((s.x - s.x.floor()) * 12).round() + 1)}\n'
                          'STI-12: ${fmt(s.y)}',
                          TextStyle(
                              color: s.barIndex == 0 ? Colors.white : Colors.amberAccent,
                              fontSize: 12),
                        )
                      : null,
              ],
            ),
          ),
          betweenBarsData: [
            BetweenBarsData(fromIndex: 2, toIndex: 3, color: forecastColor.withValues(alpha: 0.15)),
          ],
          lineBarsData: [
            LineChartBarData(
              spots: hist,
              color: historyColor,
              barWidth: 1.6,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: fc,
              color: forecastColor,
              barWidth: 2.2,
              dashArray: [5, 3],
              dotData: FlDotData(
                show: true,
                getDotPainter: (s, _, _, i) => FlDotCirclePainter(
                    radius: i == 0 ? 0 : 3, color: forecastColor, strokeWidth: 0),
              ),
            ),
            band(lo),
            band(hi),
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
    final pred = [for (final p in r) FlSpot(p.month.toDouble(), _clip(p.pred))];
    final act = [for (final p in r) FlSpot(p.month.toDouble(), _clip(p.actual))];
    final lo = [for (final p in r) FlSpot(p.month.toDouble(), _clip(p.p10))];
    final hi = [for (final p in r) FlSpot(p.month.toDouble(), _clip(p.p90))];
    final ys = [...pred, ...act, ...lo, ...hi].map((s) => s.y);
    final minY = math.min(-2.0, ys.reduce(math.min)).floorToDouble();
    final maxY = math.max(1.0, ys.reduce(math.max)).ceilToDouble();

    LineChartBarData line(List<FlSpot> s, Color c, {bool dashed = false}) => LineChartBarData(
          spots: s,
          color: c,
          barWidth: 2,
          dashArray: dashed ? [5, 3] : null,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) =>
                FlDotCirclePainter(radius: 3, color: c, strokeWidth: 0),
          ),
        );
    LineChartBarData band(List<FlSpot> s) => LineChartBarData(
        spots: s, color: Colors.transparent, barWidth: 0, dotData: const FlDotData(show: false));

    return ChartBox(
      aspectRatio: 2.2,
      maxHeight: 280,
      child: LineChart(LineChartData(
        minX: 1,
        maxX: 6,
        minY: minY,
        maxY: maxY,
        extraLinesData: thresholdLines(),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: 1,
              getTitlesWidget: (v, _) =>
                  Text(v.toInt().toString(), style: const TextStyle(fontSize: 11)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, _) => axisLabel(monthNames[v.toInt() - 1].substring(0, 3)),
            ),
          ),
        ),
        betweenBarsData: [
          BetweenBarsData(fromIndex: 2, toIndex: 3, color: forecastColor.withValues(alpha: 0.15)),
        ],
        lineBarsData: [
          line(pred, forecastColor, dashed: true),
          line(act, Colors.black87),
          band(lo),
          band(hi),
        ],
      )),
    );
  }
}
