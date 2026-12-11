import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/sti_chart.dart' show ChartBox, axisLabel;

const _models = {
  'rf': ('Random Forest', Color(0xFFC62828)),
  'linear': ('Chiziqli regressiya', Color(0xFF2E7D32)),
  'persistence': ('Persistence (o\'zgarishsiz)', Color(0xFF1565C0)),
  'climatology': ("Ko'p yillik o'rtacha", Color(0xFFEF6C00)),
};

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    final m = data.meta;
    final rs = data.retroSummary;
    final gain = (1 - rs.maeRf / rs.maePersistence) * 100;
    return PageBody(children: [
      SectionCard(
        title: "Ma'lumotlar",
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _kv('Manba', m.source),
          _kv('Davr', '${m.dataFrom} — ${m.dataTo}'),
          _kv('Hududlar', "14 (12 viloyat, Qoraqalpog'iston, Toshkent shahri)"),
          _kv("Me'yor (bazaviy davr)", m.basePeriod),
          _kv('Model', 'Random Forest (scikit-learn), har bir muddat (1–6 oy) uchun alohida'),
        ]),
      ),
      SectionCard(
        title: 'Modellarni solishtirish (test davri: ${m.testPeriod})',
        subtitle: "R² — determinatsiya koeffitsiyenti: 1 ga qanchalik yaqin bo'lsa, prognoz "
            "shunchalik aniq. Modellar test davri ma'lumotlarini o'qitishda ko'rmagan.",
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _R2Chart(metrics: data.metrics),
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 4, children: [
            for (final e in _models.values) LegendDot(color: e.$2, label: e.$1),
          ]),
          const SizedBox(height: 12),
          const Text(
            "Xulosa: 1–2 oylik muddatda Random Forest eng yaxshi natijalardan birini beradi. "
            "Muddat oshgani sari aniqlik kamayadi; 3 oydan uzoq muddatda chiziqli regressiya "
            "biroz ustun — suv tanqisligi jarayoni asosan chiziqli inersiyaga ega.",
          ),
        ]),
      ),
      SectionCard(
        title: "Real tekshiruv: 2026-yil",
        subtitle: "Model 2025-yilgacha bo'lgan ma'lumotda o'qitildi va dekabr 2025 holatidan "
            "2026-yil yanvar–iyun oylarini prognoz qildi.",
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          _Stat('Random Forest xatosi (MAE)', fmt(rs.maeRf)),
          _Stat('Persistence xatosi (MAE)', fmt(rs.maePersistence)),
          _Stat('Xato kamayishi', '${fmt(gain, 0)} %'),
          _Stat("Oraliqqa tushgan qiymatlar", '${fmt(rs.coverage, 0)} %'),
        ]),
      ),
      SectionCard(
        title: 'Qaysi omillar muhim?',
        subtitle: "3 oylik prognozda belgilarning ahamiyati (permutatsiya usuli): belgi "
            "aralashtirilganda model aniqligi qanchalik pasayadi",
        child: _ImportanceBars(items: data.importance.take(8).toList()),
      ),
      const SectionCard(
        title: 'Cheklovlar',
        child: Text(
          "• Har bir hudud uchun uning markazidagi bitta nuqta ma'lumoti olingan.\n"
          "• Satellit va reanaliz ma'lumotlari meteostansiyalardan farq qilishi mumkin.\n"
          "• Daryo oqimi va suv olish ma'lumotlari hisobga olinmagan — indeks iqlim "
          "omillariga asoslanadi.\n"
          "• Quruq hududlarda seryog'in davrlarda indeks juda katta qiymat olishi mumkin; "
          "grafiklarda shkala ±3 bilan cheklangan.",
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          "Bitiruv malakaviy ishi: «O'zbekistonda suv tanqisligi muammosini mashinali o'qitish "
          "orqali tahlil qilish va prognozlash». Ma'lumotlar yangilangan sana: ${m.generated}.",
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ),
    ]);
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 170,
              child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text(v)),
        ]),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.title, this.value);

  final String title, value;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold, color: c.primary)),
      ]),
    );
  }
}

class _R2Chart extends StatelessWidget {
  const _R2Chart({required this.metrics});

  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) {
    final bars = [
      for (final e in _models.entries)
        LineChartBarData(
          spots: [
            for (final m in metrics.where((m) => m.model == e.key))
              FlSpot(m.h.toDouble(), m.r2 ?? 0),
          ],
          color: e.value.$2,
          barWidth: 2.5,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) =>
                FlDotCirclePainter(radius: 3.5, color: e.value.$2, strokeWidth: 0),
          ),
        ),
    ];
    return ChartBox(
      aspectRatio: 2,
      maxHeight: 340,
      child: LineChart(LineChartData(
        minX: 1,
        maxX: 6,
        minY: -0.2,
        maxY: 1,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 0.2,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1),
        ),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(y: 0, color: Colors.grey.withValues(alpha: 0.6), strokeWidth: 1),
        ]),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            axisNameWidget: const Text('R²', style: TextStyle(fontSize: 12)),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 0.2,
              getTitlesWidget: (v, _) => Text(fmt(v, 1), style: const TextStyle(fontSize: 11)),
            ),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget: const Text('Prognoz muddati, oy', style: TextStyle(fontSize: 12)),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, _) => axisLabel('${v.toInt()}'),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${_models.values.elementAt(s.barIndex).$1}: ${fmt(s.y)}',
                  TextStyle(color: _models.values.elementAt(s.barIndex).$2.withValues(alpha: 1),
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
            ],
            getTooltipColor: (_) => Colors.white,
            tooltipBorder: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        lineBarsData: bars,
      )),
    );
  }
}

class _ImportanceBars extends StatelessWidget {
  const _ImportanceBars({required this.items});

  final List<Importance> items;

  @override
  Widget build(BuildContext context) {
    final maxV = items.first.value;
    final color = Theme.of(context).colorScheme.primary;
    return Column(children: [
      for (final i in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            SizedBox(width: 190, child: Text(i.name, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 14,
                    width: c.maxWidth * (i.value / maxV).clamp(0.0, 1.0),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(fmt(i.value, 3),
                  textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
            ),
          ]),
        ),
    ]);
  }
}
