import 'package:flutter/material.dart';

import 'data/models.dart';
import 'data/repository.dart';
import 'screens/about_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/scenario_screen.dart';

void main() => runApp(const WaterApp());

class WaterApp extends StatefulWidget {
  const WaterApp({super.key, this.loader = loadAppData});

  /// Ma'lumot manbasi (testlarda boshqasi berilishi mumkin).
  final Future<AppData> Function() loader;

  @override
  State<WaterApp> createState() => _WaterAppState();
}

class _WaterAppState extends State<WaterApp> {
  // Ma'lumotlar bir marta yuklanadi (har qayta chizishda emas)
  late final Future<AppData> _data = widget.loader();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Suv tanqisligi monitoringi',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0277BD)),
          cardTheme: const CardThemeData(elevation: 0.5),
        ),
        home: FutureBuilder<AppData>(
          future: _data,
          builder: (context, snap) {
            if (snap.hasError) {
              return Scaffold(
                  body: Center(child: Text("Ma'lumotlarni yuklashda xato: ${snap.error}")));
            }
            if (!snap.hasData) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return HomeShell(data: snap.data!);
          },
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.data});

  final AppData data;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Suv tanqisligi monitoringi', 'Ssenariy kalkulyatori', 'Model haqida'];
  static const _destinations = [
    (Icons.water_drop_outlined, Icons.water_drop, 'Umumiy holat'),
    (Icons.tune_outlined, Icons.tune, 'Ssenariy'),
    (Icons.insights_outlined, Icons.insights, 'Model'),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      OverviewScreen(data: widget.data),
      ScenarioScreen(data: widget.data),
      AboutScreen(data: widget.data),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final body = IndexedStack(index: _index, children: pages);

    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                        icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(
                      icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
              ],
            ),
    );
  }
}
