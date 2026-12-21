import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/analytics.dart';
import '../data/app_state.dart';
import '../data/live_weather.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/sti_chart.dart';
import '../widgets/uz_map.dart';

/// Ob-havo bo'limi: jonli holat, 48 soatlik va 16 kunlik prognoz, ob-havoning suv
/// balansiga ta'siri hamda barcha hududlar bo'yicha xarita (Open-Meteo, bepul).
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  String _id = 'toshkent_sh';
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(String id, {bool toTop = false}) {
    setState(() => _id = id);
    if (toTop && _scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final live = st.live;
    final region = st.data.region(_id);
    final w = live?.byRegion[_id];
    final wide = isWide(context);

    if (w == null) {
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          Centered(
            child: Panel(
              child: st.liveLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Row(
                      children: [
                        const IconTile(Ico.offline, color: Palette.muted),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            t(
                              "Ob-havo ma'lumotlarini olib bo'lmadi. Internet ulanishini "
                                  'tekshirib, qayta urinib ko\'ring.',
                              'Не удалось получить данные о погоде. Проверьте '
                                  'подключение к интернету и попробуйте снова.',
                              'Could not load weather data. Check your internet '
                                  'connection and try again.',
                            ),
                          ),
                        ),
                        FilledButton(
                          onPressed: st.refreshLive,
                          child: Text(t('Qayta urinish', 'Повторить', 'Retry')),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      );
    }

    return ListView(
      controller: _scroll,
      padding: EdgeInsets.zero,
      children: [
        _SkyHero(
          region: region,
          w: w,
          regions: st.data.regions,
          all: live!.byRegion,
          fetchedAt: live.fetchedAt,
          loading: st.liveLoading,
          onRefresh: st.refreshLive,
          onSelect: _select,
        ),
        const SizedBox(height: 28),
        Centered(
          child: Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wide)
                Expanded(flex: 6, child: _DailyPanel(w: w))
              else
                _DailyPanel(w: w),
              SizedBox(width: wide ? 24 : 0, height: wide ? 0 : 24),
              if (wide)
                Expanded(
                  flex: 5,
                  child: _BalancePanel(region: region, w: w),
                )
              else
                _BalancePanel(region: region, w: w),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Centered(
          child: _AllRegions(
            selected: _id,
            onSelect: (id) => _select(id, toTop: true),
          ),
        ),
        const SizedBox(height: 24),
        Centered(
          child: Panel(
            child: Wrap(
              spacing: 20,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  t('Savolingiz bormi?', 'Есть вопросы?', 'Have a question?'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                FilledButton.icon(
                  onPressed: () => widget.onOpenTab(5),
                  icon: const DuoIcon(Ico.ai, size: 18, color: Colors.white),
                  label: Text(
                    t(
                      "AI'dan ob-havo va suv balansi haqida so'rang",
                      'Спросите AI о погоде и водном балансе',
                      'Ask AI about the weather and water balance',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Centered(
          child: SourceNote(
            t(
              "Manba: Open-Meteo (CC BY 4.0) — ECMWF, DWD ICON va boshqa milliy meteorologik "
                  "modellar asosidagi prognoz. Bug'lanish — FAO-56 Penman–Monteith standart "
                  "bug'lanishi (ET0). Har bir hudud uchun nuqta — uning ma'muriy markazi.",
              'Источник: Open-Meteo (CC BY 4.0) — прогноз на основе ECMWF, DWD ICON и других '
                  'национальных метеорологических моделей. Испарение — эталонная '
                  'эвапотранспирация FAO-56 Penman–Monteith (ET0). Точка для каждого '
                  'региона — его административный центр.',
              'Source: Open-Meteo (CC BY 4.0) — forecast based on ECMWF, DWD ICON and other '
                  'national weather models. Evapotranspiration — FAO-56 Penman–Monteith '
                  'reference evapotranspiration (ET0). Each region is represented by its '
                  'administrative centre.',
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ───────────────────────────── yordamchilar ─────────────────────────────

List<String> get _weekdays => [
  t('Dushanba', 'Понедельник', 'Monday'),
  t('Seshanba', 'Вторник', 'Tuesday'),
  t('Chorshanba', 'Среда', 'Wednesday'),
  t('Payshanba', 'Четверг', 'Thursday'),
  t('Juma', 'Пятница', 'Friday'),
  t('Shanba', 'Суббота', 'Saturday'),
  t('Yakshanba', 'Воскресенье', 'Sunday'),
];

String _dayName(DateTime d, int i) => i == 0
    ? t('Bugun', 'Сегодня', 'Today')
    : i == 1
    ? t('Ertaga', 'Завтра', 'Tomorrow')
    : _weekdays[d.weekday - 1];

String _hm(DateTime? t) => t == null
    ? '—'
    : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String _deg(double t) => '${fmt(t.round() == 0 ? 0 : t, 0)}°';

/// Harorat rang shkalasi: sovuq ko'k — iliq sariq — issiq qizil.
Color tempColor(double t) {
  const stops = <(double, Color)>[
    (-20, Color(0xFF3B5BDB)),
    (-5, Color(0xFF4DABF7)),
    (5, Color(0xFF66D9E8)),
    (15, Color(0xFFFFD43B)),
    (25, Color(0xFFFF922B)),
    (35, Color(0xFFF03E3E)),
    (45, Color(0xFFA61E4D)),
  ];
  if (t <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i].$1) {
      final (a, ca) = stops[i - 1];
      final (b, cb) = stops[i];
      return Color.lerp(ca, cb, (t - a) / (b - a))!;
    }
  }
  return stops.last.$2;
}

/// Ob-havo ikonkasining rangi (oq fonda).
Color skyColor(int code, {bool day = true}) => switch (skyOf(code)) {
  Sky.clear => day ? Palette.amber : const Color(0xFF5C7CFA),
  Sky.partly => day ? const Color(0xFFE8A33A) : const Color(0xFF5C7CFA),
  Sky.cloudy || Sky.fog => const Color(0xFF7C93A6),
  Sky.drizzle || Sky.rain => Palette.precip,
  Sky.snow => const Color(0xFF4DABF7),
  Sky.storm => const Color(0xFF6741D9),
};

/// Osmon holatiga qarab sahifa boshidagi gradient.
List<Color> _skyGradient(int code, bool day) {
  if (!day) {
    return const [Color(0xFF081428), Color(0xFF173058), Color(0xFF2A4A7A)];
  }
  return switch (skyOf(code)) {
    Sky.clear => const [
      Color(0xFF0B5FA5),
      Color(0xFF1E88D0),
      Color(0xFF63B8EE),
    ],
    Sky.partly => const [
      Color(0xFF125C92),
      Color(0xFF3683BB),
      Color(0xFF7DB3DA),
    ],
    Sky.cloudy => const [
      Color(0xFF34495C),
      Color(0xFF557088),
      Color(0xFF8AA3B8),
    ],
    Sky.fog => const [Color(0xFF4F5F6D), Color(0xFF75879A), Color(0xFFA9B7C4)],
    Sky.drizzle ||
    Sky.rain => const [Color(0xFF1D3448), Color(0xFF345772), Color(0xFF5F829E)],
    Sky.snow => const [Color(0xFF3E6488), Color(0xFF6C93B8), Color(0xFFAFC9E0)],
    Sky.storm => const [
      Color(0xFF151C2B),
      Color(0xFF2D3A52),
      Color(0xFF4D5D78),
    ],
  };
}

String _soilText(double s) => s < 0.12
    ? t('quruq', 'сухо', 'dry')
    : s < 0.25
    ? t("o'rtacha", 'умеренно', 'moderate')
    : s < 0.38
    ? t('nam', 'влажно', 'moist')
    : t('juda nam', 'очень влажно', 'very moist');

// ───────────────────────────── bosh qism ─────────────────────────────

class _SkyHero extends StatelessWidget {
  const _SkyHero({
    required this.region,
    required this.w,
    required this.regions,
    required this.all,
    required this.fetchedAt,
    required this.loading,
    required this.onRefresh,
    required this.onSelect,
  });

  final Region region;
  final Map<String, RegionWeather> all;
  final RegionWeather w;
  final List<Region> regions;
  final DateTime fetchedAt;
  final bool loading;
  final VoidCallback onRefresh;
  final void Function(String id, {bool toTop}) onSelect;

  PopupMenuItem<String> _regionItem(Region r, RegionWeather? rw, bool active) =>
      PopupMenuItem<String>(
        value: r.id,
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active
                ? Palette.sky.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: active
                ? Border.all(color: Palette.sky.withValues(alpha: 0.35))
                : null,
          ),
          child: Row(
            children: [
              if (rw != null)
                DuoIcon(
                  Ico.sky(rw.code, day: rw.isDay),
                  size: 20,
                  color: active ? Palette.sky : Colors.white70,
                  tone: 0.35,
                )
              else
                const DuoIcon(Ico.location, size: 20, color: Colors.white70),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.88),
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (rw != null) ...[
                const SizedBox(width: 8),
                Text(
                  _deg(rw.temp),
                  style: TextStyle(
                    color: active ? Palette.sky : Colors.white60,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final td = w.today;
    final colors = _skyGradient(w.code, w.isDay);

    final selector = PopupMenuButton<String>(
      tooltip: t('Hududni tanlash', 'Выбрать регион', 'Select region'),
      onSelected: (id) => onSelect(id),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: const Color(0xFF0C2A40),
      surfaceTintColor: Colors.transparent,
      elevation: 18,
      shadowColor: Colors.black54,
      menuPadding: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      constraints: const BoxConstraints(
        maxHeight: 460,
        minWidth: 280,
        maxWidth: 320,
      ),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 34,
          child: Text(
            t('HUDUDNI TANLANG', 'ВЫБЕРИТЕ РЕГИОН', 'SELECT A REGION'),
            style: TextStyle(
              color: Palette.sky.withValues(alpha: 0.85),
              fontSize: 10.5,
              letterSpacing: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        for (final r in regions) _regionItem(r, all[r.id], r.id == region.id),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DuoIcon(Ico.location, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                region.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const DuoIcon(Ico.chevronDown, size: 16, color: Colors.white70),
          ],
        ),
      ),
    );

    final big = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _deg(w.temp),
          style: TextStyle(
            color: Colors.white,
            fontSize: wide ? 96 : 72,
            height: 1,
            fontWeight: FontWeight.w300,
            letterSpacing: -4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          weatherText(w.code),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          t(
            'Maks ${_deg(td.tMax)} · Min ${_deg(td.tMin)} · His qilinadi ${_deg(w.feels)}',
            'Макс ${_deg(td.tMax)} · Мин ${_deg(td.tMin)} · Ощущается ${_deg(w.feels)}',
            'High ${_deg(td.tMax)} · Low ${_deg(td.tMin)} · Feels like ${_deg(w.feels)}',
          ),
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
      ],
    );

    final metrics = <(Duo, String, String)>[
      (
        Ico.humidity,
        t('Namlik', 'Влажность', 'Humidity'),
        '${fmt(w.humidity, 0)}%',
      ),
      (
        Ico.wind,
        t('Shamol', 'Ветер', 'Wind'),
        '${fmt(w.wind, 0)} ${t('km/soat', 'км/ч', 'km/h')}, ${windDirText(w.windDir)}',
      ),
      (
        Ico.umbrella,
        t("Yog'in ehtimoli", 'Вероятность осадков', 'Chance of precipitation'),
        '${td.precipProb}% · ${fmt(td.precip, 1)} ${t('mm', 'мм', 'mm')}',
      ),
      (
        Ico.evaporation,
        t("Bug'lanish (ET0)", 'Испарение (ET0)', 'Evapotranspiration (ET0)'),
        '${fmt(td.et0, 1)} ${t('mm/kun', 'мм/сут', 'mm/day')}',
      ),
      (
        Ico.soil,
        t('Tuproq namligi', 'Влажность почвы', 'Soil moisture'),
        w.soil == null
            ? t("ma'lumot yo'q", 'нет данных', 'no data')
            : '${fmt(w.soil! * 100, 0)}% · ${_soilText(w.soil!)}',
      ),
      (
        Ico.pressure,
        t('Bosim', 'Давление', 'Pressure'),
        '${fmt(w.pressure * 0.750062, 0)} ${t('mm sim. ust.', 'мм рт. ст.', 'mmHg')}',
      ),
      (
        Ico.uv,
        t('UV indeksi', 'УФ-индекс', 'UV index'),
        '${fmt(td.uv, 0)} · ${uvText(td.uv)}',
      ),
      (
        Ico.sunrise,
        t('Quyosh', 'Солнце', 'Sun'),
        '${_hm(td.sunrise)} – ${_hm(td.sunset)}',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          // yumshoq yorug'lik dog'i
          Positioned(
            right: -120,
            top: -160,
            child: Container(
              width: 460,
              height: 460,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (w.isDay
                            ? const Color(0xFFFFE8A3)
                            : const Color(0xFF9DB7FF))
                        .withValues(alpha: 0.30),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(0, wide ? 32 : 20, 0, 26),
            child: Centered(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t(
                            'OB-HAVO · JONLI',
                            'ПОГОДА · СЕЙЧАС',
                            'WEATHER · LIVE',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        _hm(fetchedAt),
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      IconButton(
                        tooltip: t('Yangilash', 'Обновить', 'Refresh'),
                        onPressed: loading ? null : onRefresh,
                        icon: loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const DuoIcon(
                                Ico.refresh,
                                size: 20,
                                color: Colors.white,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerLeft, child: selector),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: big),
                      DuoIcon(
                        Ico.sky(w.code, day: w.isDay),
                        size: wide ? 150 : 92,
                        color: Colors.white,
                        tone: 0.35,
                      ),
                      if (wide) const SizedBox(width: 24),
                    ],
                  ),
                  const SizedBox(height: 22),
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth >= 1000
                          ? 4
                          : c.maxWidth >= 560
                          ? 3
                          : 2;
                      final cw = (c.maxWidth - (cols - 1) * 10) / cols;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final m in metrics)
                            SizedBox(
                              width: cw,
                              child: _Glass(
                                icon: m.$1,
                                label: m.$2,
                                value: m.$3,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  _HourlyStrip(hours: w.hours.take(24).toList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.icon, required this.label, required this.value});

  final Duo icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.11),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: DuoIcon(icon, size: 20, color: Colors.white, tone: 0.4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Keyingi 24 soat: harorat va yog'in ehtimoli.
class _HourlyStrip extends StatelessWidget {
  const _HourlyStrip({required this.hours});

  final List<HourWeather> hours;

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const SizedBox.shrink();
    final lo = hours.map((h) => h.temp).reduce(math.min);
    final hi = hours.map((h) => h.temp).reduce(math.max);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t('KEYINGI 24 SOAT', 'БЛИЖАЙШИЕ 24 ЧАСА', 'NEXT 24 HOURS'),
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10.5,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: hours.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, i) {
                final h = hours[i];
                // harorat "termometr" ustuni: kun ichidagi nisbiy balandlik
                final f = hi == lo ? 0.5 : (h.temp - lo) / (hi - lo);
                return SizedBox(
                  width: 50,
                  child: Column(
                    children: [
                      Text(
                        i == 0
                            ? t('Hozir', 'Сейчас', 'Now')
                            : '${h.time.hour.toString().padLeft(2, '0')}:00',
                        style: TextStyle(
                          color: i == 0 ? Colors.white : Colors.white70,
                          fontSize: 11.5,
                          fontWeight: i == 0
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: 0.25 + 0.75 * f,
                            child: Container(
                              width: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    tempColor(h.temp),
                                    tempColor(h.temp).withValues(alpha: 0.15),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _deg(h.temp),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      SizedBox(
                        height: 16,
                        child: h.precipProb >= 10
                            ? Text(
                                '${h.precipProb}%',
                                style: const TextStyle(
                                  color: Color(0xFF9BDCFF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── 16 kunlik prognoz ─────────────────────────────

class _DailyPanel extends StatelessWidget {
  const _DailyPanel({required this.w});

  final RegionWeather w;

  @override
  Widget build(BuildContext context) {
    final days = w.next;
    final lo = days.map((d) => d.tMin).reduce(math.min);
    final hi = days.map((d) => d.tMax).reduce(math.max);
    return Panel(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.calendar,
            eyebrow: t(
              '16 kunlik prognoz',
              'Прогноз на 16 дней',
              '16-day forecast',
            ),
            title: t('Kunlar kesimida', 'По дням', 'Day by day'),
            subtitle: t(
              "Harorat oralig'i, yog'in ehtimoli, yog'in miqdori va bug'lanish (ET0).",
              'Диапазон температур, вероятность и количество осадков, испарение (ET0).',
              'Temperature range, chance and amount of precipitation, evapotranspiration (ET0).',
            ),
          ),
          LayoutBuilder(
            builder: (context, c) {
              final full = c.maxWidth >= 520;
              return Column(
                children: [
                  if (full)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const SizedBox(width: 150),
                          const Spacer(),
                          SizedBox(
                            width: 64,
                            child: Text(
                              t("Yog'in", 'Осадки', 'Precip.'),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Palette.muted,
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 64,
                            child: Text(
                              'ET0',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                color: Palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (var i = 0; i < days.length; i++)
                    _DayRow(day: days[i], index: i, lo: lo, hi: hi, full: full),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.index,
    required this.lo,
    required this.hi,
    required this.full,
  });

  final DayWeather day;
  final int index;
  final double lo, hi;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final d = day;
    final today = index == 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      decoration: BoxDecoration(
        color: today ? Palette.waterLight.withValues(alpha: 0.6) : null,
        borderRadius: BorderRadius.circular(12),
        border: today
            ? null
            : const Border(top: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _dayName(d.date, index),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  '${d.date.day} ${monthShort[d.date.month - 1]}',
                  style: const TextStyle(fontSize: 11.5, color: Palette.muted),
                ),
              ],
            ),
          ),
          Tooltip(
            message: weatherText(d.code),
            child: DuoIcon(
              Ico.sky(d.code),
              size: 26,
              color: skyColor(d.code),
              tone: 0.35,
            ),
          ),
          SizedBox(
            width: 40,
            child: d.precipProb >= 10
                ? Text(
                    '${d.precipProb}%',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Palette.precip,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : null,
          ),
          SizedBox(
            width: 38,
            child: Text(
              _deg(d.tMin),
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Palette.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _RangeBar(lo: lo, hi: hi, a: d.tMin, b: d.tMax),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
            child: Text(
              _deg(d.tMax),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          if (full) ...[
            SizedBox(
              width: 64,
              child: Text(
                d.precip >= 0.1
                    ? '${fmt(d.precip, 1)} ${t('mm', 'мм', 'mm')}'
                    : '—',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12.5,
                  color: d.precip >= 0.1 ? Palette.precip : Palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              width: 64,
              child: Text(
                '${fmt(d.et0, 1)} ${t('mm', 'мм', 'mm')}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 12.5, color: Palette.evap),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Harorat oralig'i chizig'i (min — maks), butun davr shkalasida.
class _RangeBar extends StatelessWidget {
  const _RangeBar({
    required this.lo,
    required this.hi,
    required this.a,
    required this.b,
  });

  final double lo, hi, a, b;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final span = math.max(1.0, hi - lo);
      final x0 = (a - lo) / span * c.maxWidth;
      final x1 = math.max(x0 + 6, (b - lo) / span * c.maxWidth);
      return SizedBox(
        height: 8,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Palette.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Positioned(
              left: x0,
              width: math.min(c.maxWidth, x1) - x0,
              top: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    colors: [tempColor(a), tempColor(b)],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ───────────────────────────── suv balansi ─────────────────────────────

class _BalancePanel extends StatelessWidget {
  const _BalancePanel({required this.region, required this.w});

  final Region region;
  final RegionWeather w;

  @override
  Widget build(BuildContext context) {
    final b30 = w.balance30, b16 = w.balance16;
    final sti = region.current.sti;
    final name = region.shortName;
    final trend = b16 < -15
        ? t(
            "Quruq davr davom etishi kutilmoqda: bug'lanish yog'indan ancha ko'p.",
            'Ожидается продолжение сухого периода: испарение намного превышает осадки.',
            'The dry spell is expected to continue: evapotranspiration far exceeds precipitation.',
          )
        : b16 > 5
        ? t(
            "Yog'in bug'lanishdan ko'p — tuproq namligi qisman tiklanishi kutiladi.",
            'Осадки превышают испарение — ожидается частичное восстановление влажности почвы.',
            'Precipitation exceeds evapotranspiration — soil moisture is expected to partly recover.',
          )
        : t(
            "Yog'in va bug'lanish taxminan teng — vaziyat sezilarli o'zgarmasligi kutiladi.",
            'Осадки и испарение примерно равны — существенных изменений не ожидается.',
            'Precipitation and evapotranspiration are roughly equal — no significant change is expected.',
          );
    final good = b16 > 5;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.evaporation,
            iconColor: Palette.ochre,
            eyebrow: t(
              "Ob-havo → suv balansi",
              'Погода → водный баланс',
              'Weather → water balance',
            ),
            title: t(
              "Yog'in − bug'lanish",
              'Осадки − испарение',
              'Precipitation − evapotranspiration',
            ),
            subtitle: t(
              "Kunlik balansning yig'indisi: 30 kun ortga (kuzatuv) va 16 kun oldinga "
                  "(prognoz). Chiziq pastga tushsa — suv tanqisligi kuchaymoqda.",
              'Накопленный суточный баланс: 30 дней назад (наблюдения) и 16 дней вперёд '
                  '(прогноз). Линия идёт вниз — дефицит воды усиливается.',
              'Cumulative daily balance: 30 days back (observed) and 16 days ahead '
                  '(forecast). A falling line means water scarcity is intensifying.',
            ),
          ),
          _CumulativeChart(w: w),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            children: [
              LegendItem(
                color: Palette.water,
                label: t(
                  'Kuzatuv (30 kun)',
                  'Наблюдения (30 дней)',
                  'Observed (30 days)',
                ),
                line: true,
              ),
              LegendItem(
                color: Palette.forecast,
                label: t(
                  'Prognoz (16 kun)',
                  'Прогноз (16 дней)',
                  'Forecast (16 days)',
                ),
                line: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 18,
            runSpacing: 16,
            children: [
              StatBlock(
                label: t(
                  "Yog'in · 30 kun",
                  'Осадки · 30 дн.',
                  'Precip. · 30 days',
                ),
                value: fmt(w.precip30, 0),
                unit: t('mm', 'мм', 'mm'),
                color: Palette.precip,
                width: 140,
              ),
              StatBlock(
                label: t(
                  "Bug'lanish · 30 kun",
                  'Испарение · 30 дн.',
                  'ET0 · 30 days',
                ),
                value: fmt(w.et030, 0),
                unit: t('mm', 'мм', 'mm'),
                color: Palette.evap,
                width: 140,
              ),
              StatBlock(
                label: t(
                  'Balans · 30 kun',
                  'Баланс · 30 дн.',
                  'Balance · 30 days',
                ),
                value: fmtSigned(b30, 0),
                unit: t('mm', 'мм', 'mm'),
                color: b30 < 0 ? Palette.terracotta : Palette.sage,
                width: 140,
              ),
              StatBlock(
                label: t(
                  'Balans · 16 kun',
                  'Баланс · 16 дн.',
                  'Balance · 16 days',
                ),
                value: fmtSigned(b16, 0),
                unit: t('mm', 'мм', 'mm'),
                note: t('prognoz', 'прогноз', 'forecast'),
                color: b16 < 0 ? Palette.terracotta : Palette.sage,
                width: 140,
              ),
              StatBlock(
                label: t("Yog'insiz kunlar", 'Дни без осадков', 'Dry days'),
                value: '${w.dryDays30}',
                unit: '/ 30',
                width: 140,
              ),
              StatBlock(
                label: t('Tuproq namligi', 'Влажность почвы', 'Soil moisture'),
                value: w.soil == null ? '—' : fmt(w.soil! * 100, 0),
                unit: w.soil == null ? null : '%',
                note: w.soil == null
                    ? t(
                        "bu nuqtada ma'lumot yo'q",
                        'нет данных для точки',
                        'no data at this point',
                      )
                    : '${t('3–9 sm', '3–9 см', '3–9 cm')}, ${_soilText(w.soil!)}',
                width: 140,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (good ? Palette.sage : Palette.ochre).withValues(
                alpha: 0.08,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (good ? Palette.sage : Palette.ochre).withValues(
                  alpha: 0.25,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(
                  Ico.lightbulb,
                  size: 34,
                  color: good ? Palette.sage : Palette.ochre,
                  soft: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Palette.text,
                      ),
                      children: [
                        TextSpan(
                          text: '$name: ',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(
                          text: t(
                            "so'nggi 30 kunda balans ${fmtSigned(b30, 0)} mm, keyingi 16 kunda "
                                "${fmtSigned(b16, 0)} mm. $trend Joriy STI-12 = ${fmt(sti)} "
                                "(${levelLabel(levelFromSti(sti)).toLowerCase()}). STI-12 12 oylik "
                                "ko'rsatkich bo'lgani uchun qisqa muddatli ob-havo uni sekin "
                                "o'zgartiradi.",
                            'баланс за последние 30 дней ${fmtSigned(b30, 0)} мм, на ближайшие 16 дней '
                                '${fmtSigned(b16, 0)} мм. $trend Текущий STI-12 = ${fmt(sti)} '
                                '(${levelLabel(levelFromSti(sti)).toLowerCase()}). STI-12 — '
                                '12-месячный показатель, поэтому кратковременная погода меняет '
                                'его медленно.',
                            'balance over the last 30 days ${fmtSigned(b30, 0)} mm, next 16 days '
                                '${fmtSigned(b16, 0)} mm. $trend Current STI-12 = ${fmt(sti)} '
                                '(${levelLabel(levelFromSti(sti)).toLowerCase()}). Because STI-12 '
                                'is a 12-month index, short-term weather changes it only slowly.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CumulativeChart extends StatelessWidget {
  const _CumulativeChart({required this.w});

  final RegionWeather w;

  @override
  Widget build(BuildContext context) {
    final days = [...w.past, ...w.next];
    final split = w.past.length;
    var acc = 0.0;
    final cum = <double>[];
    for (final d in days) {
      acc += d.precip - d.et0;
      cum.add(acc);
    }
    final lo = math.min(0.0, cum.reduce(math.min));
    final hi = math.max(0.0, cum.reduce(math.max));
    final step = math.max(5.0, ((hi - lo) / 4 / 5).ceil() * 5.0);
    final minY = (lo / step).floor() * step;
    final maxY = math.max(step, (hi / step).ceil() * step);
    FlSpot sp(int i) => FlSpot(i.toDouble(), cum[i]);

    return ChartBox(
      aspectRatio: 2.2,
      maxHeight: 230,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (days.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: grid(interval: step),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(
              interval: step,
              reserved: 36,
              f: (v) => fmt(v, 0),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (v, _) {
                  final i = v.round();
                  if (i < 0 || i >= days.length || v != i.toDouble()) {
                    return const SizedBox.shrink();
                  }
                  if (i == split) {
                    return axisLabel(t('Bugun', 'Сегодня', 'Today'));
                  }
                  if (i % 10 != 0 || (i - split).abs() < 5) {
                    return const SizedBox.shrink();
                  }
                  final d = days[i].date;
                  return axisLabel('${d.day} ${monthShort[d.month - 1]}');
                },
              ),
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(y: 0, color: Palette.muted, strokeWidth: 1),
            ],
            verticalLines: [
              VerticalLine(
                x: split.toDouble(),
                color: Palette.muted,
                strokeWidth: 1,
                dashArray: [3, 3],
              ),
            ],
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => Palette.ink,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${days[s.x.round()].date.day} ${monthNames[days[s.x.round()].date.month - 1]}'
                    '${s.x >= split ? t(' (prognoz)', ' (прогноз)', ' (forecast)') : ''}'
                    '\n${t('Balans', 'Баланс', 'Balance')}: ${fmtSigned(s.y, 1)} ${t('mm', 'мм', 'mm')}',
                    const TextStyle(color: Colors.white, fontSize: 12),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < split; i++) sp(i)],
              color: Palette.water,
              barWidth: 2.6,
              isCurved: true,
              curveSmoothness: 0.2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Palette.water.withValues(alpha: 0.18),
                    Palette.water.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            LineChartBarData(
              spots: [for (var i = split - 1; i < days.length; i++) sp(i)],
              color: Palette.forecast,
              barWidth: 2.6,
              isCurved: true,
              curveSmoothness: 0.2,
              dashArray: [6, 4],
              dotData: const FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── barcha hududlar ─────────────────────────────

enum _Metric { temp, precip7, balance30 }

class _AllRegions extends StatefulWidget {
  const _AllRegions({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  State<_AllRegions> createState() => _AllRegionsState();
}

class _AllRegionsState extends State<_AllRegions> {
  _Metric _m = _Metric.temp;

  Color _color(RegionWeather w) => switch (_m) {
    _Metric.temp => tempColor(w.temp),
    _Metric.precip7 => Color.lerp(
      const Color(0xFFF1F5F9),
      const Color(0xFF1864AB),
      (w.precipNext / 25).clamp(0.0, 1.0),
    )!,
    _Metric.balance30 => stiColor(w.balance30 / 25),
  };

  String _value(RegionWeather w) => switch (_m) {
    _Metric.temp => _deg(w.temp),
    _Metric.precip7 => '${fmt(w.precipNext, 1)} ${t('mm', 'мм', 'mm')}',
    _Metric.balance30 => '${fmtSigned(w.balance30, 0)} ${t('mm', 'мм', 'mm')}',
  };

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final live = st.live!;
    final wide = isWide(context);
    final rows = [
      for (final r in st.data.regions)
        if (live.byRegion[r.id] != null) (r, live.byRegion[r.id]!),
    ];

    final map = SizedBox(
      height: wide ? 340 : 230,
      child: UzMap(
        geo: st.geo,
        selected: widget.selected,
        colorOf: (id) {
          final w = live.byRegion[id];
          return w == null ? Palette.line : _color(w);
        },
        tooltipOf: (id) {
          final w = live.byRegion[id];
          if (w == null) return null;
          return '${st.data.region(id).name}\n${_deg(w.temp)}, ${weatherText(w.code)}\n'
              '${t("7 kunda yog'in", 'Осадки за 7 дней', 'Precip. in 7 days')}: '
              '${fmt(w.precipNext, 1)} ${t('mm', 'мм', 'mm')}\n'
              '${t('30 kunlik balans', 'Баланс за 30 дней', '30-day balance')}: '
              '${fmtSigned(w.balance30, 0)} ${t('mm', 'мм', 'mm')}';
        },
        onTap: widget.onSelect,
      ),
    );

    final list = Column(
      children: [
        for (final (r, w) in rows)
          Material(
            color: r.id == widget.selected
                ? Palette.waterLight
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => widget.onSelect(r.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    DuoIcon(
                      Ico.sky(w.code, day: w.isDay),
                      size: 22,
                      color: skyColor(w.code, day: w.isDay),
                      tone: 0.35,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _color(w),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 70,
                      child: Text(
                        _value(w),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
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
            icon: Ico.regions,
            eyebrow: t('Barcha hududlar', 'Все регионы', 'All regions'),
            title: t(
              "O'zbekiston bo'ylab hozir",
              'Сейчас по Узбекистану',
              'Across Uzbekistan now',
            ),
            subtitle: t(
              'Hududni bosing — yuqorida uning batafsil ob-havosi ochiladi.',
              'Нажмите на регион — вверху откроется подробная погода.',
              'Tap a region to see its detailed weather above.',
            ),
            trailing: wide ? _toggle() : null,
          ),
          if (!wide) ...[_toggle(), const SizedBox(height: 14)],
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: map),
                const SizedBox(width: 24),
                Expanded(flex: 4, child: list),
              ],
            )
          else ...[
            map,
            const SizedBox(height: 14),
            list,
          ],
        ],
      ),
    );
  }

  Widget _toggle() => SegmentedButton<_Metric>(
    showSelectedIcon: false,
    segments: [
      ButtonSegment(
        value: _Metric.temp,
        label: Text(t('Harorat', 'Температура', 'Temperature')),
      ),
      ButtonSegment(
        value: _Metric.precip7,
        label: Text(t("Yog'in 7 kun", 'Осадки 7 дн.', 'Precip. 7 days')),
      ),
      ButtonSegment(
        value: _Metric.balance30,
        label: Text(t('Balans 30 kun', 'Баланс 30 дн.', 'Balance 30 days')),
      ),
    ],
    selected: {_m},
    onSelectionChanged: (s) => setState(() => _m = s.first),
  );
}
