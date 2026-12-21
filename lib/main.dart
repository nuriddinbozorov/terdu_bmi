import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'data/geo.dart';
import 'data/repository.dart';
import 'i18n/i18n.dart';
import 'platform/web_splash.dart';
import 'screens/ai_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/method_screen.dart';
import 'screens/region_screen.dart';
import 'screens/regions_screen.dart';
import 'screens/scenario_screen.dart';
import 'screens/weather_screen.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';
import 'widgets/brand.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';
import 'widgets/lang_switch.dart';
import 'widgets/weather_bubble.dart';

void main() => runApp(const WaterApp());

class WaterApp extends StatefulWidget {
  const WaterApp({super.key, this.loader, this.fetchLive = true});

  /// Ma'lumot manbasi (testlarda boshqasi berilishi mumkin).
  final Future<AppState> Function()? loader;
  final bool fetchLive;

  @override
  State<WaterApp> createState() => _WaterAppState();
}

class _WaterAppState extends State<WaterApp> {
  late final Future<AppState> _state = widget.loader?.call() ?? _load();
  bool _logoCached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Logotip kirish oynasida darhol ko'rinishi uchun oldindan yuklanadi
    if (!_logoCached) {
      _logoCached = true;
      precacheImage(const AssetImage(logoAsset), context);
    }
  }

  Future<AppState> _load() async {
    final results = await Future.wait([loadAppData(), UzGeo.load()]);
    return AppState(
      results[0] as LoadedData,
      results[1] as UzGeo,
      fetchLive: widget.fetchLive,
    );
  }

  @override
  Widget build(BuildContext context) => LangRebuilder(
    child: MaterialApp(
      onGenerateTitle: (_) => t(
        'Suv tanqisligi monitoringi',
        'Мониторинг дефицита воды',
        'Water Scarcity Monitor',
      ),
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // AppScope navigatordan yuqorida turadi — ochilgan sahifalar ham ma'lumotni ko'radi
      builder: (context, child) => FutureBuilder<AppState>(
        future: _state,
        builder: (context, snap) {
          // Ma'lumot tayyor (yoki xato) bo'lgach, vebdagi HTML kirish oynasi yopiladi
          if (snap.hasData || snap.hasError) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => hideWebSplash(),
            );
          }
          if (snap.hasError) {
            return Scaffold(
              body: Center(
                child: Text(
                  t(
                    "Ma'lumotlarni yuklashda xato: ${snap.error}",
                    'Ошибка загрузки данных: ${snap.error}',
                    'Failed to load data: ${snap.error}',
                  ),
                ),
              ),
            );
          }
          // Vebda yuklanish oynasini HTML ko'rsatadi — ikkinchisi kerak emas
          if (!snap.hasData) {
            return hasWebSplash
                ? const ColoredBox(color: Palette.ink)
                : const _Splash();
          }
          return AppScope(state: snap.data!, child: child!);
        },
      ),
      home: const HomeShell(),
    ),
  );
}

/// Kirish oynasi: ma'lumotlar yuklanguncha. web/index.html dagi HTML oynasi bilan bir xil
/// ko'rinishda — Flutter ishga tushganda almashinuv sezilmaydi.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.ink,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppLogo(size: 88),
          const SizedBox(height: 22),
          Text(
            t(
              'Suv tanqisligi monitoringi',
              'Мониторинг дефицита воды',
              'Water Scarcity Monitor',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t("Ma'lumotlar yuklanmoqda…", 'Загрузка данных…', 'Loading data…'),
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 22),
          const SizedBox(
            width: 140,
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(2)),
              child: LinearProgressIndicator(
                color: Palette.sky,
                backgroundColor: Colors.white12,
                minHeight: 3,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

typedef _Tab = (Duo, String, String);

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// Havola orqali bo'limni ochish: ?bolim=ob-havo, ?bolim=ai, ?hudud=namangan
  static const _slugs = [
    'monitoring',
    'ob-havo',
    'hududlar',
    'ssenariylar',
    'metodika',
    'ai',
  ];

  @override
  void initState() {
    super.initState();
    final q = Uri.base.queryParameters;
    final i = _slugs.indexOf(q['bolim'] ?? '');
    if (i >= 0) {
      _index = i;
      // Telefonda ob-havo alohida sahifa emas — suzuvchi oynada ochiladi
      if (i == 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !isWide(context)) _select(1);
        });
      }
    }
    final hudud = q['hudud'];
    if (hudud != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final st = AppScope.of(context);
        if (st.data.regions.any((r) => r.id == hudud)) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RegionScreen(regionId: hudud)),
          );
        }
      });
    }
  }

  static List<_Tab> get _tabs => [
    (
      Ico.monitoring,
      t('Monitoring', 'Мониторинг', 'Monitoring'),
      t('Umumiy holat va xarita', 'Общая картина и карта', 'Overview and map'),
    ),
    (
      Ico.weather,
      t('Ob-havo', 'Погода', 'Weather'),
      t('Jonli holat va prognoz', 'Сейчас и прогноз', 'Live and forecast'),
    ),
    (
      Ico.regions,
      t('Hududlar', 'Регионы', 'Regions'),
      t(
        '14 hudud, solishtirish',
        '14 регионов, сравнение',
        '14 regions, compare',
      ),
    ),
    (
      Ico.scenarios,
      t('Ssenariylar', 'Сценарии', 'Scenarios'),
      t(
        "Iqlim o'zgarishi ta'siri",
        'Влияние изменения климата',
        'Climate change impact',
      ),
    ),
    (
      Ico.method,
      t('Metodika', 'Методика', 'Methodology'),
      t('Model va aniqlik', 'Модель и точность', 'Model and accuracy'),
    ),
    (
      Ico.ai,
      t('AI tahlil', 'AI-анализ', 'AI analysis'),
      t("Ma'lumotlardan so'rang", 'Спросите о данных', 'Ask about the data'),
    ),
  ];

  /// Telefondagi pastki menyu bo'limlari (ob-havo — suzuvchi tugmada).
  static const _mobileTabs = [0, 2, 3, 4, 5];

  void _select(int i) {
    if (i == 1 && !isWide(context)) {
      if (_index == 1) setState(() => _index = 0);
      showWeatherSheet(
        context,
        builder: (ctx) => WeatherScreen(
          onOpenTab: (t) {
            Navigator.of(ctx).pop();
            _select(t);
          },
        ),
      );
      return;
    }
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pages = IndexedStack(
      index: _index,
      children: [
        DashboardScreen(onOpenTab: _select),
        WeatherScreen(onOpenTab: _select),
        const RegionsScreen(),
        const ScenarioScreen(),
        const MethodScreen(),
        const AiScreen(),
      ],
    );
    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(tabs: _tabs, index: _index, onSelect: _select),
            Expanded(child: pages),
          ],
        ),
      );
    }
    // Telefon: ob-havo sahifalar ro'yxatida emas, uning o'rniga suzuvchi tugma
    final page = _mobileTabs.contains(_index) ? _index : 0;
    return Scaffold(
      body: Column(
        children: [
          const _MobileBar(),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: IndexedStack(
                    index: page,
                    children: [
                      for (var i = 0; i < pages.children.length; i++)
                        i == 1 ? const SizedBox.shrink() : pages.children[i],
                    ],
                  ),
                ),
                Positioned.fill(
                  child: FloatingWeatherButton(onOpen: () => _select(1)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Dock(
        items: [for (final i in _mobileTabs) (_tabs[i].$1, _tabs[i].$2)],
        index: _mobileTabs.indexOf(page),
        onSelect: (k) => _select(_mobileTabs[k]),
      ),
    );
  }
}

/// Telefon: pastki "dok" menyu — to'q fon, har bir bo'lim nomi doim ko'rinadi.
class _Dock extends StatelessWidget {
  const _Dock({
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<(Duo, String)> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Palette.paper,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.inkSoft, Palette.ink],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: Palette.shadowLg,
          ),
          child: Row(
            children: [
              for (var k = 0; k < items.length; k++)
                Expanded(
                  child: _DockItem(
                    icon: items[k].$1,
                    label: items[k].$2,
                    active: k == index,
                    onTap: () => onSelect(k),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Duo icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: active,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          color: active
              ? Colors.white.withValues(alpha: 0.11)
              : Colors.transparent,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DuoIcon(
              icon,
              size: 21,
              color: active ? Palette.sky : Colors.white60,
              tone: active ? 0.45 : 0.25,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? Colors.white : Colors.white60,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Kompyuter/veb: chap yon panel.
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.tabs,
    required this.index,
    required this.onSelect,
  });

  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 252,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.ink, Color(0xFF0A2A40)],
        ),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 16, 18),
              child: Row(
                children: [
                  const AppLogo(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('Suv tanqisligi', 'Дефицит воды', 'Water scarcity'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          t(
                            'monitoring tizimi',
                            'система мониторинга',
                            'monitoring system',
                          ),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: LangSegmented(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 0, 10),
              child: Text(
                t("BO'LIMLAR", 'РАЗДЕЛЫ', 'SECTIONS'),
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 10.5,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (var i = 0; i < tabs.length; i++)
              _SideItem(
                tab: tabs[i],
                active: i == index,
                onTap: () => onSelect(i),
              ),
            const Spacer(),
            const Padding(padding: EdgeInsets.all(16), child: _StatusCard()),
          ],
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.tab,
    required this.active,
    required this.onTap,
  });

  final _Tab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    child: Material(
      color: active ? Colors.white.withValues(alpha: 0.09) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        hoverColor: Colors.white.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (active)
                IconTile(tab.$1, size: 36, color: Palette.water)
              else
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(11.5),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Center(
                    child: DuoIcon(tab.$1, size: 19, color: Colors.white70),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tab.$2,
                      style: TextStyle(
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      tab.$3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Ma'lumot manbasi holati: onlayn (GitHub Pages) yoki ilova ichidagi nusxa.
class _StatusCard extends StatelessWidget {
  const _StatusCard();

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final online = st.loaded.source == DataSource.online;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Dot(online: online),
              const SizedBox(width: 8),
              Text(
                online
                    ? t("Onlayn ma'lumot", 'Онлайн-данные', 'Live data')
                    : t('Oflayn nusxa', 'Офлайн-копия', 'Offline copy'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t(
              'Oxirgi oy: ${st.data.meta.dataTo}\nHar oy avtomatik yangilanadi',
              'Последний месяц: ${st.data.meta.dataTo}\nОбновляется ежемесячно',
              'Latest month: ${st.data.meta.dataTo}\nUpdated monthly',
            ),
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: online ? const Color(0xFF4ADE80) : Palette.amber,
      boxShadow: [
        BoxShadow(
          color: (online ? const Color(0xFF4ADE80) : Palette.amber).withValues(
            alpha: 0.5,
          ),
          blurRadius: 6,
        ),
      ],
    ),
  );
}

/// Telefon: ixcham yuqori panel.
class _MobileBar extends StatelessWidget {
  const _MobileBar();

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final online = st.loaded.source == DataSource.online;
    return Material(
      color: Palette.ink,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const AppLogo(size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t(
                      'Suv tanqisligi monitoringi',
                      'Мониторинг дефицита воды',
                      'Water Scarcity Monitor',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                ),
                _Dot(online: online),
                const SizedBox(width: 10),
                const LangMenuButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
