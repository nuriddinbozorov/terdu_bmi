import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/sti_chart.dart';

class RegionScreen extends StatefulWidget {
  const RegionScreen({super.key, required this.region});

  final Region region;

  @override
  State<RegionScreen> createState() => _RegionScreenState();
}

class _RegionScreenState extends State<RegionScreen> {
  int? _years = 3;

  @override
  Widget build(BuildContext context) {
    final r = widget.region;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      body: PageBody(children: [
        SectionCard(
          title: 'Hozirgi holat: ${monthYear(r.current.year, r.current.month)}',
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(fmt(r.current.sti),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: levelColor(r.level), fontWeight: FontWeight.bold)),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                LevelChip(r.level),
                const SizedBox(height: 4),
                const Text('STI-12 (12 oylik suv tanqisligi indeksi)'),
              ]),
            ],
          ),
        ),
        SectionCard(
          title: 'STI-12: tarix va 6 oylik prognoz',
          subtitle: "Prognoz — Random Forest modeli; soya — 10–90% ehtimollik oralig'i",
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SegmentedButton<int?>(
              segments: const [
                ButtonSegment(value: 3, label: Text('3 yil')),
                ButtonSegment(value: 10, label: Text('10 yil')),
                ButtonSegment(value: null, label: Text('Hammasi')),
              ],
              selected: {_years},
              onSelectionChanged: (s) => setState(() => _years = s.first),
            ),
            const SizedBox(height: 16),
            StiChart(region: r, years: _years),
            const SizedBox(height: 8),
            Wrap(spacing: 16, runSpacing: 4, children: [
              const LegendDot(color: historyColor, label: 'Haqiqiy qiymat'),
              const LegendDot(color: forecastColor, label: 'Prognoz', dashed: true),
              LegendDot(
                  color: levelColor(DeficitLevel.moderate),
                  label: "O'rtacha tanqislik chegarasi",
                  dashed: true),
              LegendDot(
                  color: levelColor(DeficitLevel.severe),
                  label: 'Kuchli tanqislik chegarasi',
                  dashed: true),
            ]),
          ]),
        ),
        SectionCard(
          title: 'Prognoz jadvali',
          subtitle: "1–3 oy — ishonchli prognoz, 4–6 oy — taxminiy (aniqlik muddat oshgani "
              'sari kamayadi)',
          child: _ForecastTable(region: r),
        ),
        SectionCard(
          title: "Yillik yog'in va bug'lanish",
          subtitle: "Bug'lanish yog'indan qanchalik ko'p bo'lsa, suv tanqisligi shunchalik "
              'kuchli (oxirgi 20 yil)',
          child: _AnnualChart(region: r),
        ),
        SectionCard(
          title: 'Model tekshiruvi: 2026-yil',
          subtitle: "Model faqat 2025-yilgacha bo'lgan ma'lumotda o'qitilgan. Dekabr 2025 "
              "holatidan qilingan prognoz 2026-yilning haqiqiy qiymatlari bilan solishtirilgan.",
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            RetroChart(region: r),
            const SizedBox(height: 8),
            const Wrap(spacing: 16, children: [
              LegendDot(color: forecastColor, label: 'Prognoz', dashed: true),
              LegendDot(color: Colors.black87, label: 'Haqiqiy 2026'),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _ForecastTable extends StatelessWidget {
  const _ForecastTable({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    final head = Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 20,
        headingRowHeight: 36,
        dataRowMinHeight: 40,
        dataRowMaxHeight: 48,
        columns: [
          DataColumn(label: Text('Oy', style: head)),
          DataColumn(label: Text('STI-12', style: head), numeric: true),
          DataColumn(label: Text("Oraliq (10–90%)", style: head)),
          DataColumn(label: Text('Daraja', style: head)),
          DataColumn(label: Text('Ishonchlilik', style: head)),
        ],
        rows: [
          for (final f in region.forecast)
            DataRow(cells: [
              DataCell(Text(monthYear(f.year, f.month))),
              DataCell(Text(fmt(f.sti),
                  style: TextStyle(color: levelColor(f.level), fontWeight: FontWeight.w600))),
              DataCell(Text('${fmt(f.p10)} … ${fmt(f.p90)}')),
              DataCell(LevelChip(f.level, dense: true)),
              DataCell(Text(f.reliable ? 'Ishonchli' : 'Taxminiy',
                  style: TextStyle(color: f.reliable ? null : Colors.grey[600]))),
            ]),
        ],
      ),
    );
  }
}

class _AnnualChart extends StatelessWidget {
  const _AnnualChart({required this.region});

  final Region region;

  static const precipColor = Color(0xFF1E88E5);
  static const petColor = Color(0xFFFB8C00);

  @override
  Widget build(BuildContext context) {
    final a = region.annual.sublist(region.annual.length - 20);
    final maxY = a.map((e) => e.pet > e.precip ? e.pet : e.precip).reduce((x, y) => x > y ? x : y);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChartBox(
        aspectRatio: 2.2,
        child: BarChart(BarChartData(
          maxY: (maxY / 200).ceil() * 200,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 200,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: 200,
                getTitlesWidget: (v, _) =>
                    Text(v.toInt().toString(), style: const TextStyle(fontSize: 11)),
              ),
            ),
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
              getTooltipItem: (g, _, rod, i) => BarTooltipItem(
                '${a[g.x].year}\n${i == 0 ? "Yog'in" : "Bug'lanish"}: ${rod.toY.round()} mm',
                const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < a.length; i++)
              BarChartGroupData(x: i, barsSpace: 1, barRods: [
                BarChartRodData(toY: a[i].precip, color: precipColor, width: 7),
                BarChartRodData(toY: a[i].pet, color: petColor, width: 7),
              ]),
          ],
        )),
      ),
      const SizedBox(height: 8),
      const Wrap(spacing: 16, children: [
        LegendDot(color: precipColor, label: "Yog'in, mm/yil"),
        LegendDot(color: petColor, label: "Potensial bug'lanish, mm/yil"),
      ]),
    ]);
  }
}
