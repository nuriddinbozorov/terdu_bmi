import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/analytics.dart';
import '../data/app_state.dart';
import '../data/live_weather.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/stripes_timeline.dart';
import '../widgets/uz_map.dart';
import 'region_screen.dart';
import '../widgets/icons.dart';

/// Bosh sahifa: xarita, vaqt mashinasi, jonli kuzatuv va uzoq muddatli o'zgarishlar.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _index; // vaqt shkalasidagi tanlangan oy
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay(int length, int start) {
    if (_timer != null) {
      setState(() {
        _timer!.cancel();
        _timer = null;
      });
      return;
    }
    if ((_index ?? start) >= length - 1) _index = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 70), (t) {
      setState(() {
        _index = (_index ?? 0) + 1;
        if (_index! >= length - 1) {
          _index = length - 1;
          t.cancel();
          _timer = null;
        }
      });
    });
    setState(() {});
  }

  void _openRegion(Region r) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => RegionScreen(regionId: r.id)));

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final data = st.data;
    final timeline = data.timeline;
    final now = data.historyLength - 1;
    final idx = _index ?? now;
    final tp = timeline[idx];
    final wide = isWide(context);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PhotoHero(
          image: 'assets/images/hero.jpg',
          alignment: const Alignment(0.4, 0.2),
          child: Padding(
            padding: EdgeInsets.fromLTRB(0, wide ? 36 : 24, 0, 28),
            child: Centered(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (wide)
                        Expanded(flex: 5, child: _HeroText(data: data))
                      else
                        _HeroText(data: data),
                      SizedBox(width: wide ? 32 : 0, height: wide ? 0 : 20),
                      if (wide)
                        Expanded(flex: 6, child: _heroMap(st, idx, tp, wide))
                      else
                        _heroMap(st, idx, tp, wide),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _TimeControls(
                    label:
                        '${monthYear(tp.year, tp.month)} · '
                        '${tp.isForecast ? 'prognoz' : 'kuzatuv'}',
                    playing: _timer != null,
                    atNow: idx == now,
                    onPlay: () => _togglePlay(timeline.length, idx),
                    onNow: () => setState(() {
                      _timer?.cancel();
                      _timer = null;
                      _index = now;
                    }),
                  ),
                  const SizedBox(height: 12),
                  StripesTimeline(
                    values: data.nationalSeries,
                    timeline: timeline,
                    index: idx,
                    onChanged: (i) => setState(() => _index = i),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Har bir ingichka chiziq — bir oy (mamlakat o'rtachasi). Chiziqlar ustida "
                    "surib, istalgan oyga o'ting; o'ng chetdagi past chiziqlar — 6 oylik prognoz.",
                    style: TextStyle(color: Colors.white54, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Centered(child: _LivePanel(onOpen: _openRegion)),
        const SizedBox(height: 24),
        Centered(
          child: Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wide)
                Expanded(child: _WatchList(onOpen: _openRegion))
              else
                _WatchList(onOpen: _openRegion),
              SizedBox(width: wide ? 24 : 0, height: wide ? 0 : 24),
              if (wide)
                Expanded(child: _DecadeChange(onOpen: _openRegion))
              else
                _DecadeChange(onOpen: _openRegion),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Centered(
          child: Panel(
            child: Wrap(
              spacing: 24,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  "Batafsil tahlil:",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: () => widget.onOpenTab(1),
                  icon: const DuoIcon(Ico.weather, size: 18),
                  label: const Text("Ob-havo va prognoz"),
                ),
                TextButton.icon(
                  onPressed: () => widget.onOpenTab(2),
                  icon: const DuoIcon(Ico.regions, size: 18),
                  label: const Text('Hududlarni solishtirish'),
                ),
                TextButton.icon(
                  onPressed: () => widget.onOpenTab(3),
                  icon: const DuoIcon(Ico.scenarios, size: 18),
                  label: const Text("Iqlim ssenariylari"),
                ),
                TextButton.icon(
                  onPressed: () => widget.onOpenTab(4),
                  icon: const DuoIcon(Ico.method, size: 18),
                  label: const Text('Model va metodika'),
                ),
              ],
            ),
          ),
        ),
        Centered(
          child: SourceNote(
            "Manbalar: NASA POWER (MERRA-2) oylik iqlim ma'lumotlari; Open-Meteo jonli ob-havo; "
            "${st.geo.source}. Me'yor davri: ${data.meta.basePeriod}.",
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _heroMap(AppState st, int idx, TimePoint tp, bool wide) {
    final data = st.data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: wide ? 360 : 230,
          child: UzMap(
            geo: st.geo,
            borderColor: Palette.ink,
            colorOf: (id) => stiColor(data.region(id).valueAt(idx)),
            tooltipOf: (id) {
              final r = data.region(id);
              final v = r.valueAt(idx);
              return '${r.name}\n${monthYear(tp.year, tp.month)}: STI-12 ${fmt(v)}\n'
                  '${levelLabel(levelFromSti(v))}';
            },
            onTap: (id) => _openRegion(data.region(id)),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const StiLegend(onDark: true, width: 240),
            const Spacer(),
            if (wide)
              const Text(
                'Hududni bosing — batafsil',
                style: TextStyle(color: Colors.white54, fontSize: 11.5),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    final cur = data.regions.first.current;
    final national = data.nationalAt(data.historyLength - 1);
    final deficit = data.regions
        .where((r) => r.level != DeficitLevel.normal)
        .toList();
    final risk = data.regions
        .where(
          (r) => r.forecast
              .where((f) => f.reliable)
              .any((f) => f.level != DeficitLevel.normal),
        )
        .toList();
    final headline = national <= -1
        ? "Mamlakatda suv tanqisligi kuzatilmoqda"
        : national < -0.3
        ? "Suv balansi me'yordan past"
        : national > 0.3
        ? "Suv balansi me'yordan yuqori"
        : "Suv balansi me'yor atrofida";
    final worst = data.regions.reduce(
      (a, b) => a.current.sti <= b.current.sti ? a : b,
    );
    final wide = isWide(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(
          'Holat · ${monthYear(cur.year, cur.month)}',
          color: Palette.sky,
        ),
        const SizedBox(height: 10),
        Text(
          headline,
          style: TextStyle(
            fontFamily: serif,
            color: Colors.white,
            fontSize: wide ? 40 : 30,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          "12 oylik suv tanqisligi indeksi (STI-12) yog'in va bug'lanish farqini 1981–2010 "
          "yillar me'yori bilan solishtiradi. Eng og'ir holat — ${worst.name} "
          "(${fmt(worst.current.sti)}).",
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14.5,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 28,
          runSpacing: 18,
          children: [
            StatBlock(
              label: "Mamlakat o'rtachasi",
              value: fmt(national),
              note: 'STI-12, 14 hudud',
              color: stiColor(national).computeLuminance() > 0.5
                  ? Colors.white
                  : stiColor(national),
              onDark: true,
              width: 150,
            ),
            StatBlock(
              label: 'Tanqislikdagi hududlar',
              value: '${deficit.length}',
              unit: '/ 14',
              note: deficit.isEmpty
                  ? 'hozircha yo\'q'
                  : deficit.map((r) => shortName(r.name)).join(', '),
              onDark: true,
              width: 150,
            ),
            StatBlock(
              label: '3 oylik xavf',
              value: '${risk.length}',
              unit: 'hudud',
              note: risk.isEmpty
                  ? 'tanqislik kutilmaydi'
                  : risk.map((r) => shortName(r.name)).join(', '),
              onDark: true,
              width: 150,
            ),
          ],
        ),
      ],
    );
  }
}

class _TimeControls extends StatelessWidget {
  const _TimeControls({
    required this.label,
    required this.playing,
    required this.atNow,
    required this.onPlay,
    required this.onNow,
  });

  final String label;
  final bool playing, atNow;
  final VoidCallback onPlay, onNow;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filled(
        onPressed: onPlay,
        tooltip: playing ? "To'xtatish" : "1981 yildan boshlab ko'rsatish",
        style: IconButton.styleFrom(
          backgroundColor: Palette.sky,
          foregroundColor: Palette.ink,
        ),
        icon: DuoIcon(playing ? Ico.pause : Ico.play),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "VAQT MASHINASI · 1981 → BUGUN → PROGNOZ",
              style: TextStyle(
                color: Colors.white54,
                fontSize: 10.5,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: serif,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      if (!atNow)
        TextButton(
          onPressed: onNow,
          style: TextButton.styleFrom(foregroundColor: Palette.sky),
          child: const Text('Hozirgi oyga qaytish'),
        ),
    ],
  );
}

/// Open-Meteo orqali so'nggi 30 kunlik suv balansi (yog'in − bug'lanish).
class _LivePanel extends StatelessWidget {
  const _LivePanel({required this.onOpen});

  final ValueChanged<Region> onOpen;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final live = st.live;
    Widget body;
    if (live == null && st.liveLoading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    } else if (live == null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Row(
          children: [
            const DuoIcon(Ico.offline, color: Palette.muted),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Jonli ma'lumotlarni olib bo'lmadi. Internet ulanishini tekshiring.",
              ),
            ),
            OutlinedButton(
              onPressed: st.refreshLive,
              child: const Text('Qayta urinish'),
            ),
          ],
        ),
      );
    } else {
      final rows = [
        for (final r in st.data.regions)
          if (live.byRegion[r.id] != null) (r, live.byRegion[r.id]!),
      ]..sort((a, b) => a.$2.balance30.compareTo(b.$2.balance30));
      final maxV = rows
          .map((e) => math.max(e.$2.precip30, e.$2.et030))
          .fold<double>(1, math.max);
      body = Column(
        children: [
          const _LiveHeader(),
          for (final (r, w) in rows)
            _LiveRow(region: r, w: w, maxV: maxV, onTap: () => onOpen(r)),
        ],
      );
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.rain,
            eyebrow: 'Jonli kuzatuv · Open-Meteo',
            title: "So'nggi 30 kun: yog'in va bug'lanish",
            subtitle: live == null
                ? null
                : "Yangilandi: ${dateShort(live.fetchedAt)}, "
                      "${live.fetchedAt.hour.toString().padLeft(2, '0')}:"
                      "${live.fetchedAt.minute.toString().padLeft(2, '0')}. Bug'lanish — FAO-56 "
                      "standart bug'lanishi (ET0). Balans manfiy bo'lsa, tuproq va suv "
                      "havzalaridan yo'qotilgan suv yog'in bilan qoplanmagan.",
            trailing: IconButton(
              tooltip: 'Yangilash',
              onPressed: st.liveLoading ? null : st.refreshLive,
              icon: const DuoIcon(Ico.refresh),
            ),
          ),
          body,
        ],
      ),
    );
  }
}

class _LiveHeader extends StatelessWidget {
  const _LiveHeader();

  @override
  Widget build(BuildContext context) {
    const s = TextStyle(
      fontSize: 11,
      color: Palette.muted,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const SizedBox(width: 130, child: Text('HUDUD', style: s)),
          Expanded(
            child: Wrap(
              spacing: 14,
              children: const [
                LegendItem(color: Palette.precip, label: "Yog'in, mm"),
                LegendItem(color: Palette.evap, label: "Bug'lanish (ET0), mm"),
              ],
            ),
          ),
          const SizedBox(
            width: 70,
            child: Text('BALANS', style: s, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({
    required this.region,
    required this.w,
    required this.maxV,
    required this.onTap,
  });

  final Region region;
  final RegionWeather w;
  final double maxV;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget bar(double v, Color c) => LayoutBuilder(
      builder: (context, cons) => Container(
        height: 7,
        width: math.max(2, cons.maxWidth * v / maxV),
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
    final bal = w.balance30;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 130,
              child: Text(
                shortName(region.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: bar(w.precip30, Palette.precip),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          fmt(w.precip30, 0),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFeatures: tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: bar(w.et030, Palette.evap),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          fmt(w.et030, 0),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFeatures: tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 70,
              child: Text(
                '${bal > 0 ? '+' : ''}${fmt(bal, 0)}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabular,
                  color: bal < 0 ? Palette.terracotta : Palette.water,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eng og'ir holatdagi hududlar: joriy qiymat, so'nggi 2 yil va 3 oylik prognoz.
class _WatchList extends StatelessWidget {
  const _WatchList({required this.onOpen});

  final ValueChanged<Region> onOpen;

  @override
  Widget build(BuildContext context) {
    final regions = [...AppScope.of(context).data.regions]
      ..sort((a, b) => a.current.sti.compareTo(b.current.sti));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Ico.warning,
            eyebrow: 'Diqqat markazida',
            title: "Eng quruq 5 hudud",
            subtitle: "Joriy STI-12, so'nggi 24 oy va 3 oydan keyingi prognoz",
          ),
          for (final r in regions.take(5))
            InkWell(
              onTap: () => onOpen(r),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Palette.line)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 38,
                      color: stiColor(r.current.sti),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shortName(r.name),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          LevelBadge(r.level),
                        ],
                      ),
                    ),
                    Expanded(flex: 3, child: Sparkline(r.lastMonths(24))),
                    SizedBox(
                      width: 64,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            fmt(r.current.sti),
                            style: const TextStyle(
                              fontFamily: serif,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '→ ${fmt(r.forecast[2].sti)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Palette.muted,
                            ),
                          ),
                        ],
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

/// O'n yilliklar solishtiruvi: tanqislik oylari ulushi 1991–2000 va 2016–2025.
class _DecadeChange extends StatelessWidget {
  const _DecadeChange({required this.onOpen});

  final ValueChanged<Region> onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final r in AppScope.of(context).data.regions)
        (r, r.deficitShare(1991, 2000), r.deficitShare(2016, 2025)),
    ]..sort((a, b) => (b.$3 - b.$2).compareTo(a.$3 - a.$2));
    final maxV = rows
        .map((e) => math.max(e.$2, e.$3))
        .fold<double>(10, math.max);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Ico.trendUp,
            eyebrow: "Uzoq muddatli o'zgarish",
            title: "Tanqislik oylari: 1990-yillar va bugun",
            subtitle: "Oylarning necha foizida STI-12 ≤ −1 bo'lgan",
          ),
          Wrap(
            spacing: 14,
            children: const [
              LegendItem(color: Palette.sky, label: '1991–2000'),
              LegendItem(color: Palette.terracotta, label: '2016–2025'),
            ],
          ),
          const SizedBox(height: 8),
          for (final (r, a, b) in rows)
            InkWell(
              onTap: () => onOpen(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        shortName(r.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 14,
                        child: CustomPaint(
                          painter: _DumbbellPainter(a / maxV, b / maxV),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 52,
                      child: Text(
                        '${b - a >= 0 ? '+' : ''}${fmt(b - a, 0)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabular,
                          color: b > a ? Palette.terracotta : Palette.water,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Text(
            "O'ngdagi son — farq, foiz punktlarida.",
            style: TextStyle(fontSize: 11, color: Palette.muted),
          ),
        ],
      ),
    );
  }
}

class _DumbbellPainter extends CustomPainter {
  _DumbbellPainter(this.a, this.b);

  final double a, b;

  @override
  void paint(Canvas canvas, Size s) {
    final y = s.height / 2;
    canvas.drawLine(
      Offset(0, y),
      Offset(s.width, y),
      Paint()
        ..color = Palette.line
        ..strokeWidth = 1,
    );
    final xa = a * s.width, xb = b * s.width;
    canvas.drawLine(
      Offset(xa, y),
      Offset(xb, y),
      Paint()
        ..color = Palette.muted.withValues(alpha: 0.5)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(xa, y), 4.5, Paint()..color = Palette.sky);
    canvas.drawCircle(Offset(xb, y), 4.5, Paint()..color = Palette.terracotta);
  }

  @override
  bool shouldRepaint(_DumbbellPainter old) => old.a != a || old.b != b;
}
