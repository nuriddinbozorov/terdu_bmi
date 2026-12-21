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
import '../widgets/year_explorer.dart';
import 'region_screen.dart';
import '../widgets/icons.dart';
import '../i18n/i18n.dart';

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

  /// Qo'lda kiritilgan yillar oralig'i. null — vaqt shkalasidagi oyning yili olinadi.
  (int, int)? _years;

  /// Xarita oraliq o'rtachasini ko'rsatadimi (bir necha yil kiritilganda)
  bool get _rangeOnMap => _years != null && _years!.$1 != _years!.$2;

  void _scrub(int i) => setState(() {
    _index = i;
    _years = null;
  });

  void _showYears(int from, int to) => setState(() {
    _timer?.cancel();
    _timer = null;
    _years = (from, to);
    _index = AppScope.of(context).data.indexOfYearEnd(to);
  });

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
    _years = null;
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
    final (yFrom, yTo) =
        _years ??
        // oy tanlanganda — uning yili; joriy (tugamagan) yil o'rniga so'nggi to'liq yil
        (
          math.min(tp.year, data.lastAnnualYear),
          math.min(tp.year, data.lastAnnualYear),
        );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PhotoHero(
          image: 'assets/images/hero.jpg',
          alignment: const Alignment(0.5, 0.1),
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
                    label: _rangeOnMap
                        ? t(
                            "$yFrom–$yTo · o'rtacha STI-12",
                            '$yFrom–$yTo · среднее STI-12',
                            '$yFrom–$yTo · mean STI-12',
                          )
                        : '${monthYear(tp.year, tp.month)} · '
                              '${tp.isForecast ? t('prognoz', 'прогноз', 'forecast') : t('kuzatuv', 'наблюдение', 'observed')}',
                    playing: _timer != null,
                    atNow: idx == now && _years == null,
                    onPlay: () => _togglePlay(timeline.length, idx),
                    onNow: () => setState(() {
                      _timer?.cancel();
                      _timer = null;
                      _years = null;
                      _index = now;
                    }),
                    input: YearRangeInput(
                      from: yFrom,
                      to: yTo,
                      minYear: data.firstYear,
                      maxYear: data.lastYear,
                      onSubmit: _showYears,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StripesTimeline(
                    values: data.nationalSeries,
                    timeline: timeline,
                    index: idx,
                    onChanged: _scrub,
                    range: _rangeOnMap
                        ? (
                            data.regions.first.history.indexWhere(
                              (m) => m.year == _years!.$1,
                            ),
                            data.indexOfYearEnd(_years!.$2),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t(
                      "Har bir ingichka chiziq — bir oy (mamlakat o'rtachasi). Chiziqlar ustida "
                          "surib, istalgan oyga o'ting; o'ng chetdagi past chiziqlar — 6 oylik prognoz.",
                      'Каждая тонкая полоса — один месяц (среднее по стране). Проведите по полосам, '
                          'чтобы перейти к любому месяцу; низкие полосы справа — прогноз на 6 месяцев.',
                      'Each thin stripe is one month (national mean). Drag across the stripes to jump '
                          'to any month; the short stripes on the right are the 6-month forecast.',
                    ),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Centered(
          child: YearsPanel(
            data: data,
            from: yFrom,
            to: yTo,
            onPickYear: (y) => _showYears(y, y),
            onOpen: _openRegion,
          ),
        ),
        const SizedBox(height: 24),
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
        Centered(child: _ExploreGrid(onOpenTab: widget.onOpenTab)),
        const SizedBox(height: 40),
        SiteFooter(
          sources: t(
            "NASA POWER (MERRA-2) oylik iqlim ma'lumotlari · Open-Meteo jonli ob-havo · "
                "${st.geo.source}. Me'yor davri: ${data.meta.basePeriod}.",
            'NASA POWER (MERRA-2) — месячные климатические данные · Open-Meteo — погода в реальном времени · '
                '${st.geo.source}. Базовый период: ${data.meta.basePeriod}.',
            'NASA POWER (MERRA-2) monthly climate data · Open-Meteo live weather · '
                '${st.geo.source}. Baseline period: ${data.meta.basePeriod}.',
          ),
        ),
      ],
    );
  }

  double _mapValue(Region r, int idx) =>
      _rangeOnMap ? r.meanSti(_years!.$1, _years!.$2) : r.valueAt(idx);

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
            colorOf: (id) => stiColor(_mapValue(data.region(id), idx)),
            tooltipOf: (id) {
              final r = data.region(id);
              final v = _mapValue(r, idx);
              final when = _rangeOnMap
                  ? t(
                      "${_years!.$1}–${_years!.$2} o'rtachasi",
                      'среднее ${_years!.$1}–${_years!.$2}',
                      '${_years!.$1}–${_years!.$2} mean',
                    )
                  : monthYear(tp.year, tp.month);
              return '${r.name}\n$when: STI-12 ${fmt(v)}\n'
                  '${levelLabel(levelFromSti(v))}';
            },
            onTap: (id) => _openRegion(data.region(id)),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const StiLegend(onDark: true, width: 240),
            const SizedBox(width: 16),
            if (wide)
              // Uzun tarjimalar (ruscha) shkalaga yopishmasligi uchun o'ngga tekislanib, kerak bo'lsa qatorga bo'linadi
              Expanded(
                child: Text(
                  t(
                    'Hududni bosing — batafsil',
                    'Нажмите на регион — подробнее',
                    'Click a region for details',
                  ),
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                ),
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
        ? t(
            'Mamlakatda suv tanqisligi kuzatilmoqda',
            'В стране наблюдается дефицит воды',
            'The country is facing water scarcity',
          )
        : national < -0.3
        ? t(
            "Suv balansi me'yordan past",
            'Водный баланс ниже нормы',
            'Water balance below normal',
          )
        : national > 0.3
        ? t(
            "Suv balansi me'yordan yuqori",
            'Водный баланс выше нормы',
            'Water balance above normal',
          )
        : t(
            "Suv balansi me'yor atrofida",
            'Водный баланс около нормы',
            'Water balance near normal',
          );
    final worst = data.regions.reduce(
      (a, b) => a.current.sti <= b.current.sti ? a : b,
    );
    final wide = isWide(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(
          '${t('Holat', 'Состояние', 'Status')} · ${monthYear(cur.year, cur.month)}',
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
          t(
            "12 oylik suv tanqisligi indeksi (STI-12) yog'in va bug'lanish farqini 1981–2010 "
                "yillar me'yori bilan solishtiradi. Eng og'ir holat — ${worst.name} "
                "(${fmt(worst.current.sti)}).",
            'Индекс дефицита воды за 12 месяцев (STI-12) сравнивает разницу осадков и испарения '
                'с нормой 1981–2010 гг. Наиболее тяжёлое положение — ${worst.name} '
                '(${fmt(worst.current.sti)}).',
            'The 12-month water scarcity index (STI-12) compares precipitation minus evaporation '
                'with the 1981–2010 baseline. The worst situation is in ${worst.name} '
                '(${fmt(worst.current.sti)}).',
          ),
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14.5,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 24),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GlassStat(
                StatBlock(
                  label: t("O'rtacha STI-12", 'Среднее STI-12', 'Mean STI-12'),
                  value: fmt(national),
                  note: t(
                    "14 hudud bo'yicha",
                    'по 14 регионам',
                    'across 14 regions',
                  ),
                  color: stiColor(national).computeLuminance() > 0.5
                      ? Colors.white
                      : stiColor(national),
                  onDark: true,
                  width: double.infinity,
                ),
              ),
              const SizedBox(width: 10),
              _GlassStat(
                StatBlock(
                  label: t('Tanqislikda', 'В дефиците', 'In deficit'),
                  value: '${deficit.length}',
                  unit: '/ 14',
                  note: deficit.isEmpty
                      ? t("hozircha yo'q", 'пока нет', 'none so far')
                      : deficit.map((r) => r.shortName).join(', '),
                  onDark: true,
                  width: double.infinity,
                ),
              ),
              const SizedBox(width: 10),
              _GlassStat(
                StatBlock(
                  label: t('3 oylik xavf', 'Риск на 3 мес.', '3-month risk'),
                  value: '${risk.length}',
                  unit: t('hudud', 'рег.', 'regions'),
                  note: risk.isEmpty
                      ? t(
                          'tanqislik kutilmaydi',
                          'дефицит не ожидается',
                          'no deficit expected',
                        )
                      : risk.map((r) => r.shortName).join(', '),
                  onDark: true,
                  width: double.infinity,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Batafsil tahlil" kartalari: boshqa bo'limlarga kirish.
class _ExploreGrid extends StatelessWidget {
  const _ExploreGrid({required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        1,
        Ico.weather,
        t('Ob-havo va prognoz', 'Погода и прогноз', 'Weather and forecast'),
        t(
          '16 kunlik prognoz, suv balansi',
          'Прогноз на 16 дней, водный баланс',
          '16-day forecast, water balance',
        ),
        Palette.precip,
      ),
      (
        2,
        Ico.regions,
        t('Hududlarni solishtirish', 'Сравнение регионов', 'Compare regions'),
        t(
          '14 hudud, tarix va prognoz',
          '14 регионов, история и прогноз',
          '14 regions, history and forecast',
        ),
        Palette.water,
      ),
      (
        3,
        Ico.scenarios,
        t('Iqlim ssenariylari', 'Климатические сценарии', 'Climate scenarios'),
        t(
          "Harorat va yog'in o'zgarsa",
          'Если изменятся температура и осадки',
          'If temperature and precipitation change',
        ),
        Palette.ochre,
      ),
      (
        4,
        Ico.method,
        t('Model va metodika', 'Модель и методика', 'Model and methodology'),
        t(
          'Random Forest, aniqlik',
          'Random Forest, точность',
          'Random Forest, accuracy',
        ),
        Palette.forecast,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(t('Batafsil tahlil', 'Подробный анализ', 'Detailed analysis')),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 4 : 2;
            final w = (c.maxWidth - (cols - 1) * 14) / cols;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final (i, icon, title, sub, color) in items)
                  SizedBox(
                    width: w,
                    child: _ExploreCard(
                      icon: icon,
                      title: title,
                      subtitle: sub,
                      color: color,
                      onTap: () => onOpenTab(i),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ExploreCard extends StatefulWidget {
  const _ExploreCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final Duo icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ExploreCard> createState() => _ExploreCardState();
}

class _ExploreCardState extends State<_ExploreCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _hover
              ? widget.color.withValues(alpha: 0.35)
              : Palette.line.withValues(alpha: 0.8),
        ),
        boxShadow: _hover ? Palette.shadowLg : Palette.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconTile(widget.icon, size: 40, color: widget.color),
                    const Spacer(),
                    DuoIcon(
                      Ico.arrowRight,
                      size: 18,
                      color: _hover ? widget.color : Palette.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  widget.title,
                  maxLines: 2,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: Palette.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.subtitle,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 12, color: Palette.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Hero ustidagi shisha effektli kichik karta.
class _GlassStat extends StatelessWidget {
  const _GlassStat(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: EdgeInsets.all(isWide(context) ? 16 : 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: child,
    ),
  );
}

class _TimeControls extends StatelessWidget {
  const _TimeControls({
    required this.label,
    required this.playing,
    required this.atNow,
    required this.onPlay,
    required this.onNow,
    required this.input,
  });

  final String label;
  final bool playing, atNow;
  final VoidCallback onPlay, onNow;
  final Widget input;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final head = _head(MediaQuery.sizeOf(context).width >= 480);
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: head),
          const SizedBox(width: 16),
          input,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [head, const SizedBox(height: 14), input],
    );
  }

  Widget _head(bool roomy) => Row(
    children: [
      IconButton.filled(
        onPressed: onPlay,
        tooltip: playing
            ? t("To'xtatish", 'Остановить', 'Pause')
            : t(
                "1981 yildan boshlab ko'rsatish",
                'Показать с 1981 года',
                'Play from 1981',
              ),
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
            Text(
              t(
                'VAQT MASHINASI · 1981 → BUGUN → PROGNOZ',
                'МАШИНА ВРЕМЕНИ · 1981 → СЕГОДНЯ → ПРОГНОЗ',
                'TIME MACHINE · 1981 → TODAY → FORECAST',
              ),
              style: const TextStyle(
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
          child: Text(
            roomy
                ? t(
                    'Hozirgi oyga qaytish',
                    'К текущему месяцу',
                    'Back to current month',
                  )
                : t('Bugun', 'Сегодня', 'Today'),
          ),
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
            Expanded(
              child: Text(
                t(
                  "Jonli ma'lumotlarni olib bo'lmadi. Internet ulanishini tekshiring.",
                  'Не удалось получить актуальные данные. Проверьте подключение к интернету.',
                  'Could not load live data. Check your internet connection.',
                ),
              ),
            ),
            OutlinedButton(
              onPressed: st.refreshLive,
              child: Text(t('Qayta urinish', 'Повторить', 'Retry')),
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
            eyebrow: t(
              'Jonli kuzatuv · Open-Meteo',
              'Онлайн-мониторинг · Open-Meteo',
              'Live monitoring · Open-Meteo',
            ),
            title: t(
              "So'nggi 30 kun: yog'in va bug'lanish",
              'Последние 30 дней: осадки и испарение',
              'Last 30 days: precipitation and evapotranspiration',
            ),
            subtitle: live == null ? null : _updatedNote(live.fetchedAt),
            trailing: IconButton(
              tooltip: t('Yangilash', 'Обновить', 'Refresh'),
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

String _updatedNote(DateTime at) {
  final time =
      '${dateShort(at)}, ${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';
  return t(
    "Yangilandi: $time. Bug'lanish — FAO-56 "
        "standart bug'lanishi (ET0). Balans manfiy bo'lsa, tuproq va suv "
        "havzalaridan yo'qotilgan suv yog'in bilan qoplanmagan.",
    'Обновлено: $time. Испарение — эталонная эвапотранспирация '
        'по FAO-56 (ET0). Отрицательный баланс означает, что потери воды из почвы '
        'и водоёмов не покрыты осадками.',
    'Updated: $time. Evapotranspiration is the FAO-56 reference '
        'evapotranspiration (ET0). A negative balance means water lost from soil '
        'and water bodies was not replaced by precipitation.',
  );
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
          SizedBox(
            width: 130,
            child: Text(t('HUDUD', 'РЕГИОН', 'REGION'), style: s),
          ),
          Expanded(
            child: Wrap(
              spacing: 14,
              children: [
                LegendItem(
                  color: Palette.precip,
                  label: t("Yog'in, mm", 'Осадки, мм', 'Precipitation, mm'),
                ),
                LegendItem(
                  color: Palette.evap,
                  label: t(
                    "Bug'lanish (ET0), mm",
                    'Испарение (ET0), мм',
                    'Evapotranspiration (ET0), mm',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 70,
            child: Text(
              t('BALANS', 'БАЛАНС', 'BALANCE'),
              style: s,
              textAlign: TextAlign.right,
            ),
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
                region.shortName,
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
          SectionTitle(
            icon: Ico.warning,
            eyebrow: t('Diqqat markazida', 'В центре внимания', 'In focus'),
            title: t(
              'Eng quruq 5 hudud',
              '5 самых засушливых регионов',
              '5 driest regions',
            ),
            subtitle: t(
              "Joriy STI-12, so'nggi 24 oy va 3 oydan keyingi prognoz",
              'Текущий STI-12, последние 24 месяца и прогноз через 3 месяца',
              'Current STI-12, last 24 months and 3-month-ahead forecast',
            ),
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
                            r.shortName,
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
          SectionTitle(
            icon: Ico.trendUp,
            eyebrow: t(
              "Uzoq muddatli o'zgarish",
              'Долгосрочные изменения',
              'Long-term change',
            ),
            title: t(
              'Tanqislik oylari: 1990-yillar va bugun',
              'Месяцы дефицита: 1990-е и сегодня',
              'Deficit months: 1990s vs today',
            ),
            subtitle: t(
              "Oylarning necha foizida STI-12 ≤ −1 bo'lgan",
              'Доля месяцев (%) со STI-12 ≤ −1',
              'Share of months (%) with STI-12 ≤ −1',
            ),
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
                        r.shortName,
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
          Text(
            t(
              "O'ngdagi son — farq, foiz punktlarida.",
              'Число справа — разница в процентных пунктах.',
              'The number on the right is the difference in percentage points.',
            ),
            style: const TextStyle(fontSize: 11, color: Palette.muted),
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
