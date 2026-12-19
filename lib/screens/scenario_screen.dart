import 'package:flutter/material.dart';

import '../widgets/brand.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/uz_map.dart';
import '../widgets/icons.dart';

/// "Agar ... bo'lsa" tahlili: harorat va yog'in o'zgarishining suv tanqisligiga ta'siri.
/// Natijalar fizik suv balansi formulasi bilan oldindan hisoblangan (ml/04_export.py).
class ScenarioScreen extends StatefulWidget {
  const ScenarioScreen({super.key});

  @override
  State<ScenarioScreen> createState() => _ScenarioScreenState();
}

class _ScenarioScreenState extends State<ScenarioScreen> {
  String? _region; // null — butun mamlakat
  double _dt = 1.5;
  int _dp = -10;

  static const _presets = [
    ('Hozirgi iqlim', 0.0, 0),
    ("Mo'tadil isish", 1.0, 0),
    ("Isish + kam yog'in", 2.0, -10),
    ("Og'ir ssenariy", 3.0, -20),
  ];

  Scenario _get(AppData data, double dt, int dp, [String? id]) {
    final rid = id ?? _region;
    if (rid != null) {
      return data.regions.firstWhere((r) => r.id == rid).scenario(dt, dp);
    }
    final all = [for (final r in data.regions) r.scenario(dt, dp)];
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
    final st = AppScope.of(context);
    final data = st.data;
    final meta = data.meta;
    final s = _get(data, _dt, _dp);
    final b = _get(data, 0, 0);
    final wide = isWide(context);
    final name = _region == null
        ? "Butun O'zbekiston"
        : data.regions.firstWhere((r) => r.id == _region).name;

    final controls = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Eyebrow('Ssenariy parametrlari'),
          const SizedBox(height: 14),
          _SliderRow(
            label: 'Harorat',
            value: '${fmtSigned(_dt, 1)} °C',
            slider: Slider(
              value: _dt,
              min: meta.scenarioDt.first,
              max: meta.scenarioDt.last,
              divisions: meta.scenarioDt.length - 1,
              onChanged: (v) => setState(() => _dt = (v * 2).round() / 2),
            ),
          ),
          _SliderRow(
            label: "Yog'in",
            value: '${_dp > 0 ? '+' : ''}$_dp %',
            slider: Slider(
              value: _dp.toDouble(),
              min: meta.scenarioDp.first.toDouble(),
              max: meta.scenarioDp.last.toDouble(),
              divisions: meta.scenarioDp.length - 1,
              onChanged: (v) => setState(() => _dp = (v / 10).round() * 10),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, dt, dp) in _presets)
                ChoiceChip(
                  label: Text(label),
                  selected: _dt == dt && _dp == dp,
                  onSelected: (_) => setState(() {
                    _dt = dt;
                    _dp = dp;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Eyebrow('Natija · $name')),
              if (_region != null)
                TextButton(
                  onPressed: () => setState(() => _region = null),
                  child: const Text("Butun mamlakat"),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 20,
            children: [
              _Result(
                label: 'Tanqislik oylari',
                value: '${fmt(s.deficitShare, 0)} %',
                delta: s.deficitShare - b.deficitShare,
                unit: 'p.p.',
                worseIfUp: true,
              ),
              _Result(
                label: 'Kuchli tanqislik oylari',
                value: '${fmt(s.severeShare, 0)} %',
                delta: s.severeShare - b.severeShare,
                unit: 'p.p.',
                worseIfUp: true,
              ),
              _Result(
                label: "O'rtacha STI-12",
                value: fmt(s.sti),
                delta: s.sti - b.sti,
                unit: '',
                worseIfUp: false,
              ),
              _Result(
                label: "Yillik suv defitsiti",
                value: '${fmt(s.pet - s.precip, 0)} mm',
                delta: (s.pet - s.precip) - (b.pet - b.precip),
                unit: 'mm',
                worseIfUp: true,
                digits: 0,
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Qavs ichida — hozirgi iqlimga nisbatan o'zgarish.",
            style: TextStyle(fontSize: 11.5, color: Palette.muted),
          ),
        ],
      ),
    );

    final map = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Eyebrow(
            'Tanqislik oylari ulushi · ${fmtSigned(_dt, 1)} °C, '
            "yog'in ${_dp > 0 ? '+' : ''}$_dp %",
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: wide ? 330 : 220,
            child: UzMap(
              geo: st.geo,
              selected: _region,
              colorOf: (id) =>
                  shareColor(_get(data, _dt, _dp, id).deficitShare),
              tooltipOf: (id) {
                final r = data.regions.firstWhere((x) => x.id == id);
                final v = _get(data, _dt, _dp, id);
                final v0 = _get(data, 0, 0, id);
                return '${r.name}\nTanqislik oylari: ${fmt(v.deficitShare, 0)} % '
                    '(hozir ${fmt(v0.deficitShare, 0)} %)';
              },
              onTap: (id) =>
                  setState(() => _region = _region == id ? null : id),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                width: 160,
                height: 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      for (var i = 0; i <= 10; i++) shareColor(i * 10.0),
                    ],
                  ),
                ),
              ),
              const Text(
                '0 → 100 % oylar',
                style: TextStyle(fontSize: 11, color: Palette.muted),
              ),
              const Text(
                '· Hududni bosing — natijalar shu hudud uchun',
                style: TextStyle(fontSize: 11, color: Palette.muted),
              ),
            ],
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.only(top: 28, bottom: 32),
      children: [
        const Centered(
          child: PageBanner(
            image: 'assets/images/scenario.jpg',
            alignment: Alignment(0.5, 0.1),
            icon: Ico.scenarios,
            eyebrow: "Iqlim o'zgarishi ssenariylari",
            title: "Agar harorat ko'tarilsa va yog'in kamaysa-chi?",
            subtitle:
                "2016–2025 yillardagi haqiqiy oylik ma'lumotlarga tanlangan o'zgarish "
                "qo'shiladi, bug'lanish va suv balansi qayta hisoblanadi.",
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: controls),
                    const SizedBox(width: 20),
                    Expanded(flex: 6, child: map),
                  ],
                )
              : Column(children: [controls, const SizedBox(height: 20), map]),
        ),
        const SizedBox(height: 20),
        Centered(
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  icon: Ico.matrix,
                  eyebrow: 'Sezgirlik matritsasi · $name',
                  title: 'Barcha ssenariylar',
                  subtitle:
                      "Har bir katakcha — tanqislik oylari ulushi (%). Katakchani bosib "
                      "ssenariyni tanlang.",
                ),
                _Matrix(
                  meta: meta,
                  value: (dt, dp) => _get(data, dt, dp).deficitShare,
                  dt: _dt,
                  dp: _dp,
                  onTap: (dt, dp) => setState(() {
                    _dt = dt;
                    _dp = dp;
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Centered(
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Usul haqida'),
                SizedBox(height: 8),
                Text(
                  "Ssenariylar mashinali o'qitish modeli emas, fizik suv balansi formulasi bilan "
                  "hisoblanadi: potensial bug'lanish Tornthveyt formulasi bo'yicha haroratdan "
                  "topiladi, yog'in berilgan foizga o'zgartiriladi, so'ngra STI-12 1981–2010 me'yori "
                  "bo'yicha qayta hisoblanadi. Tornthveyt formulasi haroratga sezgir bo'lgani uchun "
                  "isishning ta'siri biroz oshirib ko'rsatilishi mumkin — natijalarni yo'nalish va "
                  "nisbiy taqqoslash sifatida talqin qilish tavsiya etiladi.",
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.slider,
  });

  final String label, value;
  final Widget slider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontFamily: serif,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
        ],
      ),
      slider,
    ],
  );
}

class _Result extends StatelessWidget {
  const _Result({
    required this.label,
    required this.value,
    required this.delta,
    required this.unit,
    required this.worseIfUp,
    this.digits = 1,
  });

  final String label, value, unit;
  final double delta;
  final bool worseIfUp;
  final int digits;

  @override
  Widget build(BuildContext context) {
    final worse = worseIfUp ? delta > 0.05 : delta < -0.005;
    final better = worseIfUp ? delta < -0.05 : delta > 0.005;
    final c = worse
        ? Palette.terracotta
        : (better ? Palette.water : Palette.muted);
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Palette.muted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: serif,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          Text(
            '(${fmtSigned(delta, digits)}${unit.isEmpty ? '' : ' $unit'})',
            style: TextStyle(
              fontSize: 12,
              color: c,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Matrix extends StatelessWidget {
  const _Matrix({
    required this.meta,
    required this.value,
    required this.dt,
    required this.dp,
    required this.onTap,
  });

  final Meta meta;
  final double Function(double dt, int dp) value;
  final double dt;
  final int dp;
  final void Function(double dt, int dp) onTap;

  @override
  Widget build(BuildContext context) {
    const w = 72.0, h = 38.0;
    const head = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: Palette.muted,
    );
    Widget cell(Widget child, {Color? color, bool sel = false}) => Container(
      width: w,
      height: h,
      margin: const EdgeInsets.all(1.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: sel ? Border.all(color: Palette.ink, width: 2.2) : null,
      ),
      child: child,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              cell(const Text("ΔT \\ yog'in", style: head)),
              for (final p in meta.scenarioDp)
                cell(Text('${p > 0 ? '+' : ''}$p %', style: head)),
            ],
          ),
          for (final t in meta.scenarioDt)
            Row(
              children: [
                cell(Text('${fmtSigned(t, 1)} °C', style: head)),
                for (final p in meta.scenarioDp)
                  Builder(
                    builder: (context) {
                      final v = value(t, p);
                      final bg = shareColor(v);
                      return InkWell(
                        onTap: () => onTap(t, p),
                        child: cell(
                          Text(
                            fmt(v, 0),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: tabular,
                              color: onColor(bg),
                            ),
                          ),
                          color: bg,
                          sel: t == dt && p == dp,
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
