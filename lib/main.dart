import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'data/geo.dart';
import 'data/repository.dart';
import 'screens/ai_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/method_screen.dart';
import 'screens/regions_screen.dart';
import 'screens/scenario_screen.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';
import 'widgets/brand.dart';
import 'widgets/common.dart';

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

  Future<AppState> _load() async {
    final results = await Future.wait([loadAppData(), UzGeo.load()]);
    return AppState(results[0] as LoadedData, results[1] as UzGeo, fetchLive: widget.fetchLive);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Suv tanqisligi monitoringi',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // AppScope navigatordan yuqorida turadi — ochilgan sahifalar ham ma'lumotni ko'radi
        builder: (context, child) => FutureBuilder<AppState>(
          future: _state,
          builder: (context, snap) {
            if (snap.hasError) {
              return Scaffold(
                  body: Center(child: Text("Ma'lumotlarni yuklashda xato: ${snap.error}")));
            }
            if (!snap.hasData) return const _Splash();
            return AppScope(state: snap.data!, child: child!);
          },
        ),
        home: const HomeShell(),
      );
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Palette.ink,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LogoMark(size: 56, light: true),
            SizedBox(height: 20),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                  color: Palette.sky, backgroundColor: Colors.white12, minHeight: 2),
            ),
          ]),
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _tabs = [
    (Icons.public, 'Monitoring'),
    (Icons.grid_view_rounded, 'Hududlar'),
    (Icons.tune_rounded, 'Ssenariylar'),
    (Icons.science_outlined, 'Metodika'),
    (Icons.auto_awesome_outlined, 'AI tahlil'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pages = [
      DashboardScreen(onOpenTab: (i) => setState(() => _index = i)),
      const RegionsScreen(),
      const ScenarioScreen(),
      const MethodScreen(),
      const AiScreen(),
    ];
    return Scaffold(
      body: Column(children: [
        _TopBar(
          wide: wide,
          index: _index,
          tabs: _tabs,
          onSelect: (i) => setState(() => _index = i),
        ),
        Expanded(child: IndexedStack(index: _index, children: pages)),
      ]),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              height: 64,
              backgroundColor: Palette.surface,
              indicatorColor: Palette.waterLight,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final t in _tabs) NavigationDestination(icon: Icon(t.$1), label: t.$2),
              ],
            ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.wide, required this.index, required this.tabs,
      required this.onSelect});

  final bool wide;
  final int index;
  final List<(IconData, String)> tabs;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final online = st.loaded.source == DataSource.online;
    return Material(
      color: Palette.ink,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 60,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white10)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            const LogoMark(size: 26, light: true),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Suv tanqisligi monitoringi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: serif,
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600)),
                  if (wide)
                    const Text("O'zbekiston · 14 hudud · mashinali o'qitish asosida prognoz",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            if (wide) ...[
              const Spacer(),
              for (var i = 0; i < tabs.length; i++)
                _NavLink(label: tabs[i].$2, active: i == index, onTap: () => onSelect(i)),
            ],
            const SizedBox(width: 16),
            Tooltip(
              message: online
                  ? "Ma'lumotlar internetdan olindi (har oy yangilanadi)"
                  : "Internetga ulanib bo'lmadi — ilova ichidagi nusxa ishlatilmoqda",
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: online ? const Color(0xFF6FD3A6) : Palette.ochre,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    wide
                        ? '${online ? 'Onlayn' : 'Oflayn'} · ${st.data.meta.dataTo}'
                        : (online ? 'Onlayn' : 'Oflayn'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: active ? Palette.sky : Colors.transparent, width: 2.5),
            ),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active ? Colors.white : Colors.white60,
                  fontWeight: FontWeight.w600,
                  fontSize: 14)),
        ),
      );
}
