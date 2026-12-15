import 'package:flutter/material.dart';

import '../widgets/brand.dart';
import '../data/analytics.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/sti_chart.dart';
import '../widgets/uz_map.dart';
import 'region_screen.dart';
import '../widgets/icons.dart';

enum _Sort { dry, name, change }

/// Hududlar ro'yxati va solishtirish (4 tagacha hudud).
class RegionsScreen extends StatefulWidget {
  const RegionsScreen({super.key});

  @override
  State<RegionsScreen> createState() => _RegionsScreenState();
}

class _RegionsScreenState extends State<RegionsScreen> {
  final _selected = <String>[];
  _Sort _sort = _Sort.dry;
  int _years = 10;

  void _toggle(String id) => setState(() {
    if (_selected.contains(id)) {
      _selected.remove(id);
    } else if (_selected.length < 4) {
      _selected.add(id);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bir vaqtda 4 tagacha hududni solishtirish mumkin'),
        ),
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final regions = [...st.data.regions];
    switch (_sort) {
      case _Sort.dry:
        regions.sort((a, b) => a.current.sti.compareTo(b.current.sti));
      case _Sort.name:
        regions.sort((a, b) => a.name.compareTo(b.name));
      case _Sort.change:
        double ch(Region r) =>
            r.deficitShare(2016, 2025) - r.deficitShare(1991, 2000);
        regions.sort((a, b) => ch(b).compareTo(ch(a)));
    }
    final chosen = [for (final id in _selected) st.data.region(id)];

    return ListView(
      padding: const EdgeInsets.only(top: 28, bottom: 32),
      children: [
        Centered(
          child: const PageBanner(
            image: 'assets/images/fields.jpg',
            icon: Ico.regions,
            eyebrow: '14 hudud',
            title: 'Hududlar kesimida tahlil',
            subtitle:
                "Kartani bosing — hudud sahifasi ochiladi. Belgilash orqali 4 tagacha "
                "hududni bir grafikda solishtiring.",
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                const DuoIcon(Ico.sort, size: 18, color: Palette.muted),
                const SizedBox(width: 8),
                const Text(
                  'Saralash:',
                  style: TextStyle(color: Palette.muted, fontSize: 13),
                ),
                const SizedBox(width: 10),
                Flexible(child: _sortButtons()),
              ],
            ),
          ),
        ),
        if (chosen.isNotEmpty)
          Centered(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _ComparePanel(
                regions: chosen,
                years: _years,
                onYears: (y) => setState(() => _years = y),
                onClear: () => setState(_selected.clear),
              ),
            ),
          ),
        Centered(
          child: LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 1000 ? 3 : (c.maxWidth > 640 ? 2 : 1);
              final w = (c.maxWidth - (cols - 1) * 16) / cols;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final r in regions)
                    SizedBox(
                      width: w,
                      child: _RegionCard(
                        region: r,
                        selectedIndex: _selected.indexOf(r.id),
                        onToggle: () => _toggle(r.id),
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RegionScreen(regionId: r.id),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sortButtons() => SegmentedButton<_Sort>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: _Sort.dry, label: Text('Eng quruq')),
      ButtonSegment(value: _Sort.change, label: Text("O'zgarish")),
      ButtonSegment(value: _Sort.name, label: Text('A–Z')),
    ],
    selected: {_sort},
    onSelectionChanged: (s) => setState(() => _sort = s.first),
  );
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({
    required this.region,
    required this.selectedIndex,
    required this.onToggle,
    required this.onOpen,
  });

  final Region region;
  final int selectedIndex;
  final VoidCallback onToggle, onOpen;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final r = region;
    final sel = selectedIndex >= 0;
    final a = r.deficitShare(1991, 2000), b = r.deficitShare(2016, 2025);
    return Material(
      color: Palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: sel ? compareColors[selectedIndex] : Palette.line,
              width: sel ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 64,
                    height: 56,
                    child: UzMap(
                      geo: st.geo,
                      focus: r.id,
                      padding: 2,
                      colorOf: (id) =>
                          id == r.id ? stiColor(r.current.sti) : Palette.paper,
                      borderColor: Palette.line,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        LevelBadge(r.level),
                      ],
                    ),
                  ),
                  Text(
                    fmt(r.current.sti),
                    style: TextStyle(
                      fontFamily: serif,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: r.level == DeficitLevel.normal
                          ? Palette.ink
                          : levelColor(r.level),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Sparkline(r.lastMonths(36), height: 40),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Tanqislik oylari: ${fmt(a, 0)}% → ${fmt(b, 0)}%",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Palette.muted,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: sel
                        ? 'Solishtirishdan olib tashlash'
                        : "Solishtirishga qo'shish",
                    child: InkWell(
                      onTap: onToggle,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DuoIcon(
                              sel ? Ico.checked : Ico.unchecked,
                              size: 18,
                              color: sel
                                  ? compareColors[selectedIndex]
                                  : Palette.muted,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'Solishtirish',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComparePanel extends StatelessWidget {
  const _ComparePanel({
    required this.regions,
    required this.years,
    required this.onYears,
    required this.onClear,
  });

  final List<Region> regions;
  final int years;
  final ValueChanged<int> onYears;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(
      fontSize: 11,
      color: Palette.muted,
      fontWeight: FontWeight.w700,
    );
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      decoration: header
          ? null
          : const BoxDecoration(
              border: Border(top: BorderSide(color: Palette.line)),
            ),
      children: [
        for (var i = 0; i < cells.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Text(
              cells[i],
              textAlign: i == 0 ? TextAlign.left : TextAlign.right,
              style: header
                  ? head
                  : TextStyle(
                      fontSize: 13,
                      fontFeatures: tabular,
                      fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
                      color: i == 0
                          ? compareColors[regions.indexWhere(
                              (r) => shortName(r.name) == cells[0],
                            )]
                          : Palette.text,
                    ),
            ),
          ),
      ],
    );

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.chart,
            eyebrow: 'Solishtirish',
            title: regions.map((r) => shortName(r.name)).join(' · '),
            trailing: TextButton(
              onPressed: onClear,
              child: const Text('Tozalash'),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 5, label: Text('5 yil')),
                ButtonSegment(value: 10, label: Text('10 yil')),
                ButtonSegment(value: 45, label: Text('1981–')),
              ],
              selected: {years},
              onSelectionChanged: (s) => onYears(s.first),
            ),
          ),
          const SizedBox(height: 14),
          CompareChart(regions: regions, years: years),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 620),
              child: Table(
                columnWidths: const {0: FlexColumnWidth(1.6)},
                children: [
                  row([
                    'HUDUD',
                    'STI-12 HOZIR',
                    '3 OYDAN KEYIN',
                    "YOG'IN, MM",
                    "BUG'LANISH, MM",
                    'TANQISLIK 2016–25',
                  ], header: true),
                  for (final r in regions)
                    row([
                      shortName(r.name),
                      fmt(r.current.sti),
                      fmt(r.forecast[2].sti),
                      fmt(r.meanPrecip, 0),
                      fmt(r.meanPet, 0),
                      '${fmt(r.deficitShare(2016, 2025), 0)} %',
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
