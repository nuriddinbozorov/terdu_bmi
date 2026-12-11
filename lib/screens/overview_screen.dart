import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import 'region_screen.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key, required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    final regions = [...data.regions]..sort((a, b) => a.current.sti.compareTo(b.current.sti));
    final cur = regions.first.current;
    int count(DeficitLevel l) => regions.where((r) => r.level == l).length;
    // Keyingi 3 oyda (ishonchli prognoz) tanqislik kutilayotgan hududlar
    final risk = regions
        .where((r) => r.forecast
            .where((f) => f.reliable)
            .any((f) => f.level != DeficitLevel.normal))
        .toList();

    return PageBody(children: [
      SectionCard(
        title: "Hozirgi holat: ${monthYear(cur.year, cur.month)}",
        subtitle: "12 oylik suv tanqisligi indeksi (STI-12) bo'yicha, 14 hudud",
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          for (final l in DeficitLevel.values)
            _CountBox(level: l, count: count(l)),
        ]),
      ),
      if (risk.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: levelColor(DeficitLevel.moderate).withValues(alpha: 0.4)),
          ),
          child: ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: levelColor(DeficitLevel.moderate)),
            title: const Text('Keyingi 3 oyda tanqislik kutilmoqda'),
            subtitle: Text(risk.map((r) => r.name).join(', ')),
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text('Hududlar (eng og\'ir holatdan boshlab)',
            style: Theme.of(context).textTheme.titleMedium),
      ),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 900 ? 3 : (c.maxWidth > 560 ? 2 : 1);
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: (c.maxWidth / cols) / 118,
          children: [for (final r in regions) _RegionCard(region: r)],
        );
      }),
      const SizedBox(height: 8),
      const _IndexExplanation(),
    ]);
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox({required this.level, required this.count});

  final DeficitLevel level;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = levelColor(level);
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$count',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: c, fontWeight: FontWeight.bold)),
        Text(levelLabel(level), style: TextStyle(color: c)),
      ]),
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    final f3 = region.forecast.firstWhere((f) => f.h == 3);
    final diff = f3.sti - region.current.sti;
    final trendIcon = diff > 0.15
        ? Icons.trending_up
        : (diff < -0.15 ? Icons.trending_down : Icons.trending_flat);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RegionScreen(region: region))),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: levelColor(region.level), width: 5)),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(region.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              Text(fmt(region.current.sti),
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: levelColor(region.level))),
            ]),
            const SizedBox(height: 6),
            LevelChip(region.level, dense: true),
            const Spacer(),
            Row(children: [
              Icon(trendIcon, size: 16, color: Colors.grey[700]),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${monthNames[f3.month - 1]} prognozi: ${fmt(f3.sti)}',
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _IndexExplanation extends StatelessWidget {
  const _IndexExplanation();

  @override
  Widget build(BuildContext context) => const SectionCard(
        title: 'STI-12 nima?',
        child: Text(
          "Suv tanqisligi indeksi oxirgi 12 oydagi suv balansini (yog'in minus bug'lanish) "
          "shu hudud va shu oy uchun ko'p yillik me'yor (1981–2010) bilan solishtiradi. "
          "0 — me'yor, manfiy qiymat — me'yordan quruqroq, musbat — namroq.\n"
          "• STI > −1: normal\n"
          "• −1,5 < STI ≤ −1: o'rtacha tanqislik\n"
          "• STI ≤ −1,5: kuchli tanqislik",
        ),
      );
}
