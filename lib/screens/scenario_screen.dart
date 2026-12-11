import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/format.dart';
import '../widgets/common.dart';

const _allId = 'all';

/// "Agar ... bo'lsa" kalkulyatori: harorat va yog'in o'zgarishi suv tanqisligiga qanday
/// ta'sir qilishini ko'rsatadi. Natijalar oldindan hisoblangan (ml/04_export.py).
class ScenarioScreen extends StatefulWidget {
  const ScenarioScreen({super.key, required this.data});

  final AppData data;

  @override
  State<ScenarioScreen> createState() => _ScenarioScreenState();
}

class _ScenarioScreenState extends State<ScenarioScreen> {
  String _region = _allId;
  double _dt = 1.0;
  int _dp = -10;

  /// Tanlangan hudud yoki barcha hududlar o'rtachasi uchun ssenariy natijasi.
  Scenario _get(double dt, int dp) {
    if (_region != _allId) {
      return widget.data.regions.firstWhere((r) => r.id == _region).scenario(dt, dp);
    }
    final all = [for (final r in widget.data.regions) r.scenario(dt, dp)];
    double avg(double Function(Scenario) f) =>
        all.map(f).reduce((a, b) => a + b) / all.length;
    return Scenario(
      dt: dt,
      dp: dp,
      sti: avg((s) => s.sti),
      deficitShare: avg((s) => s.deficitShare),
      severeShare: avg((s) => s.severeShare),
      precip: avg((s) => s.precip),
      pet: avg((s) => s.pet),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.data.meta;
    final s = _get(_dt, _dp);
    final b = _get(0, 0);

    return PageBody(children: [
      SectionCard(
        title: "Iqlim o'zgarishi ssenariysi",
        subtitle: "${meta.scenarioPeriod} yillardagi haqiqiy ob-havo ma'lumotlariga tanlangan "
            "o'zgarishlar qo'shilib, suv balansi qayta hisoblanadi.",
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownMenu<String>(
            initialSelection: _region,
            label: const Text('Hudud'),
            width: 320,
            onSelected: (v) => setState(() => _region = v ?? _allId),
            dropdownMenuEntries: [
              const DropdownMenuEntry(value: _allId, label: "Butun O'zbekiston (o'rtacha)"),
              for (final r in widget.data.regions) DropdownMenuEntry(value: r.id, label: r.name),
            ],
          ),
          const SizedBox(height: 16),
          Text('Harorat o\'zgarishi: ${fmtSigned(_dt, 1)} °C'),
          Slider(
            value: _dt,
            min: meta.scenarioDt.first,
            max: meta.scenarioDt.last,
            divisions: meta.scenarioDt.length - 1,
            label: '${fmtSigned(_dt, 1)} °C',
            onChanged: (v) => setState(() => _dt = (v * 2).round() / 2),
          ),
          Text("Yog'in o'zgarishi: ${_dp > 0 ? '+' : ''}$_dp %"),
          Slider(
            value: _dp.toDouble(),
            min: meta.scenarioDp.first.toDouble(),
            max: meta.scenarioDp.last.toDouble(),
            divisions: meta.scenarioDp.length - 1,
            label: '${_dp > 0 ? '+' : ''}$_dp %',
            onChanged: (v) => setState(() => _dp = (v / 10).round() * 10),
          ),
        ]),
      ),
      SectionCard(
        title: 'Natija',
        subtitle: "Qavs ichida — hozirgi iqlimga (o'zgarishsiz) nisbatan farq",
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          _ResultBox(
            title: 'Tanqislik oylari ulushi',
            value: '${fmt(s.deficitShare, 1)} %',
            delta: '${fmtSigned(s.deficitShare - b.deficitShare, 1)} p.p.',
            color: levelColor(DeficitLevel.moderate),
            worse: s.deficitShare > b.deficitShare,
          ),
          _ResultBox(
            title: 'Kuchli tanqislik oylari',
            value: '${fmt(s.severeShare, 1)} %',
            delta: '${fmtSigned(s.severeShare - b.severeShare, 1)} p.p.',
            color: levelColor(DeficitLevel.severe),
            worse: s.severeShare > b.severeShare,
          ),
          _ResultBox(
            title: "O'rtacha STI-12",
            value: fmt(s.sti),
            delta: fmtSigned(s.sti - b.sti),
            color: levelColor(levelFromSti(s.sti)),
            worse: s.sti < b.sti,
          ),
          _ResultBox(
            title: "Yillik suv defitsiti (bug'lanish − yog'in)",
            value: '${(s.pet - s.precip).round()} mm',
            delta: '${fmtSigned((s.pet - s.precip) - (b.pet - b.precip), 0)} mm',
            color: Colors.blueGrey,
            worse: (s.pet - s.precip) > (b.pet - b.precip),
          ),
        ]),
      ),
      SectionCard(
        title: 'Barcha ssenariylar jadvali: tanqislik oylari ulushi, %',
        subtitle: "Katakchani bosib ssenariyni tanlash mumkin",
        child: _Grid(
          meta: meta,
          value: (dt, dp) => _get(dt, dp).deficitShare,
          selectedDt: _dt,
          selectedDp: _dp,
          onTap: (dt, dp) => setState(() {
            _dt = dt;
            _dp = dp;
          }),
        ),
      ),
      const SectionCard(
        title: 'Usul haqida',
        child: Text(
          "Ssenariylar fizik suv balansi formulasi bilan hisoblanadi: potensial bug'lanish "
          "Tornthveyt formulasi bo'yicha haroratdan topiladi, yog'in esa berilgan foizga "
          "o'zgartiriladi. Natija — shu iqlim sharoitida oylarning qancha qismida suv "
          "tanqisligi (STI-12 ≤ −1) kuzatilishi. Tornthveyt formulasi haroratga sezgir, shuning "
          "uchun isishning ta'siri biroz oshirib ko'rsatilishi mumkin.",
        ),
      ),
    ]);
  }
}

class _ResultBox extends StatelessWidget {
  const _ResultBox({
    required this.title,
    required this.value,
    required this.delta,
    required this.color,
    required this.worse,
  });

  final String title, value, delta;
  final Color color;
  final bool worse;

  @override
  Widget build(BuildContext context) => Container(
        width: 210,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: color, fontWeight: FontWeight.bold)),
          Text('($delta)',
              style: TextStyle(
                  fontSize: 12,
                  color: worse ? levelColor(DeficitLevel.severe) : levelColor(DeficitLevel.normal))),
        ]),
      );
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.meta,
    required this.value,
    required this.selectedDt,
    required this.selectedDp,
    required this.onTap,
  });

  final Meta meta;
  final double Function(double dt, int dp) value;
  final double selectedDt;
  final int selectedDp;
  final void Function(double dt, int dp) onTap;

  Color _cellColor(double v) {
    // 0% — yashil, 50% — to'q sariq, 100% — qizil
    final t = (v / 100).clamp(0.0, 1.0);
    return t < 0.5
        ? Color.lerp(const Color(0xFFC8E6C9), const Color(0xFFFFCC80), t * 2)!
        : Color.lerp(const Color(0xFFFFCC80), const Color(0xFFE57373), (t - 0.5) * 2)!;
  }

  @override
  Widget build(BuildContext context) {
    const cellW = 64.0, cellH = 36.0;
    final small = Theme.of(context).textTheme.bodySmall;
    Widget cell(Widget child, {Color? color, bool selected = false}) => Container(
          width: cellW,
          height: cellH,
          alignment: Alignment.center,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: selected ? Border.all(color: Colors.black87, width: 2) : null,
          ),
          child: child,
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          cell(Text("ΔT \\ ΔP", style: small)),
          for (final dp in meta.scenarioDp)
            cell(Text('${dp > 0 ? '+' : ''}$dp %',
                style: small?.copyWith(fontWeight: FontWeight.bold))),
        ]),
        for (final dt in meta.scenarioDt)
          Row(children: [
            cell(Text('${fmtSigned(dt, 1)} °C',
                style: small?.copyWith(fontWeight: FontWeight.bold))),
            for (final dp in meta.scenarioDp)
              InkWell(
                onTap: () => onTap(dt, dp),
                child: cell(
                  Text(fmt(value(dt, dp), 0), style: const TextStyle(fontSize: 13)),
                  color: _cellColor(value(dt, dp)),
                  selected: dt == selectedDt && dp == selectedDp,
                ),
              ),
          ]),
      ]),
    );
  }
}
