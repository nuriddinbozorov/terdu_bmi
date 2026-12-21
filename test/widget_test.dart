import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:water_problem/data/ai_client.dart';
import 'package:water_problem/data/analytics.dart';
import 'package:water_problem/data/app_state.dart';
import 'package:water_problem/data/live_weather.dart';
import 'package:water_problem/data/geo.dart';
import 'package:water_problem/data/models.dart';
import 'package:water_problem/data/repository.dart';
import 'package:water_problem/i18n/i18n.dart';
import 'package:water_problem/main.dart';
import 'package:water_problem/screens/regions_screen.dart';

AppData _load() => AppData.fromJson(
  jsonDecode(File('assets/data/app_data.json').readAsStringSync())
      as Map<String, dynamic>,
);

UzGeo _geo() =>
    UzGeo.parse(File('assets/geo/uz_regions.json').readAsStringSync());

void main() {
  group('Tanqislik darajasi', () {
    test("chegaralar to'g'ri", () {
      expect(levelFromSti(0.3), DeficitLevel.normal);
      expect(levelFromSti(-0.99), DeficitLevel.normal);
      expect(levelFromSti(-1.0), DeficitLevel.moderate);
      expect(levelFromSti(-1.49), DeficitLevel.moderate);
      expect(levelFromSti(-1.5), DeficitLevel.severe);
      expect(levelFromSti(-2.7), DeficitLevel.severe);
    });
  });

  group("JSON ma'lumotlari", () {
    final data = _load();

    test("14 hudud va to'liq bo'limlar", () {
      expect(data.regions, hasLength(14));
      for (final r in data.regions) {
        expect(r.forecast, hasLength(6), reason: r.name);
        expect(r.retro, hasLength(6), reason: r.name);
        expect(r.history, isNotEmpty, reason: r.name);
        expect(
          r.scenarios,
          hasLength(data.meta.scenarioDt.length * data.meta.scenarioDp.length),
          reason: r.name,
        );
      }
    });

    test("prognoz oralig'i prognozni o'z ichiga oladi", () {
      for (final r in data.regions) {
        for (final f in r.forecast) {
          expect(f.p10, lessThanOrEqualTo(f.sti));
          expect(f.p90, greaterThanOrEqualTo(f.sti));
        }
      }
    });

    test('ssenariy: isish tanqislikni kamaytirmaydi', () {
      for (final r in data.regions) {
        for (final dp in data.meta.scenarioDp) {
          final shares = [
            for (final dt in data.meta.scenarioDt)
              r.scenario(dt, dp).deficitShare,
          ];
          for (var i = 1; i < shares.length; i++) {
            expect(
              shares[i],
              greaterThanOrEqualTo(shares[i - 1]),
              reason: '${r.name} dp=$dp',
            );
          }
        }
      }
    });

    test('vaqt shkalasi: barcha hududlarda tarix bir xil uzunlikda, oxirida 6 oy prognoz', () {
      final n = data.regions.first.history.length;
      for (final r in data.regions) {
        expect(r.history.length, n, reason: r.name);
      }
      final t = data.timeline;
      expect(t.length, n + 6);
      expect(t.where((p) => p.isForecast), hasLength(6));
      expect(data.nationalSeries, hasLength(t.length));
    });
  });

  test("xarita: 14 hudud chegarasi, ID lar ma'lumot bilan mos", () {
    final geo = _geo();
    final ids = _load().regions.map((r) => r.id).toSet();
    expect(geo.rings.keys.toSet(), ids);
    for (final id in ids) {
      expect(geo.rings[id], isNotEmpty, reason: id);
    }
  });

  group('AI tahlilchi', () {
    http.Client mock(Map<String, Object> body, {int status = 200}) =>
        MockClient(
          (_) async => http.Response(
            jsonEncode(body),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        );

    test("mavzudan tashqari javob belgilanadi, tarixga qo'shilmaydi", () async {
      final r = await askAi(
        [ChatMessage(true, 'Palov retsepti?')],
        '',
        client: mock({'answer': 'Faqat BMI mavzusida...', 'offTopic': true}),
      );
      expect(r.offTopic, isTrue);
      final h = [ChatMessage(false, r.text, offTopic: r.offTopic)];
      expect(h.where((m) => !m.offTopic), isEmpty);
    });

    test("oddiy javob va server xatosi", () async {
      final ok = await askAi(
        [ChatMessage(true, 'STI-12 nima?')],
        '',
        client: mock({'answer': "STI-12 — ..."}),
      );
      expect(ok.offTopic, isFalse);
      expect(
        askAi(
          [ChatMessage(true, 'x')],
          '',
          client: mock({'error': 'band'}, status: 502),
        ),
        throwsA(isA<AiException>()),
      );
    });
  });

  // Kompyuter (veb) va telefon o'lchamlarida: ekranlar ochiladi, element chiqib ketmaydi
  for (final (name, size) in [
    ('kompyuter', const Size(1366, 2600)),
    ('telefon', const Size(390, 844)),
  ]) {
    testWidgets('ilova ochiladi va ekranlar almashadi ($name)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final state = AppState(
        LoadedData(_load(), DataSource.bundled),
        _geo(),
        fetchLive: false,
      );
      state.live = LiveWeather({
        for (final r in state.data.regions)
          r.id: parseRegionWeather(_fakeWeather(r.lat)),
      }, DateTime(2026, 12, 15, 9));
      await tester.pumpWidget(WaterApp(loader: () async => state));
      await tester.pumpAndSettle();

      expect(
        find.text('VAQT MASHINASI · 1981 → BUGUN → PROGNOZ'),
        findsOneWidget,
      );
      // Yilni qo'lda kiritish: 2000–2005 oralig'i ma'lumotlari chiqadi
      await tester.enterText(find.byType(TextField).at(0), '2000');
      await tester.enterText(find.byType(TextField).at(1), '2005');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text("2000–2005 · o'rtacha STI-12"), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('2000–2005 yillar'),
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      expect(find.text('2000–2005 yillar'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Eng quruq 5 hudud'),
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 8000));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '1900');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('yillar uchun mavjud'), findsOneWidget);

      // Monitoring sahifasini oxirigacha aylantirish
      await tester.drag(find.byType(ListView).first, const Offset(0, -4000));
      await tester.pumpAndSettle();

      // Ob-havo
      await openTab(tester, 'Ob-havo');
      await tester.pumpAndSettle();
      expect(find.text('KEYINGI 24 SOAT'), findsOneWidget);
      final weatherScroll = find.byWidget(
        tester.widget<Scrollable>(
          find
              .ancestor(
                of: find.text('KEYINGI 24 SOAT'),
                matching: find.byType(Scrollable),
              )
              .last,
        ),
      );
      await tester.dragUntilVisible(
        find.text("O'zbekiston bo'ylab hozir"),
        weatherScroll,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Yog'in 7 kun"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Namangan').last);
      await tester.pumpAndSettle();
      expect(find.text('Namangan viloyati'), findsWidgets);
      // Telefonda ob-havo pastdan chiqqan oynada — yopiladi
      final close = find.byKey(const Key('weather-sheet-close'));
      if (close.evaluate().isNotEmpty) {
        await tester.tap(close);
        await tester.pumpAndSettle();
      }

      // Hududlar
      await openTab(tester, 'Hududlar');
      await tester.pumpAndSettle();
      expect(find.text('Hududlar kesimida tahlil'), findsOneWidget);
      await tester.tap(find.text('Namangan viloyati'));
      await tester.pumpAndSettle();
      expect(find.text('STI-12 dinamikasi'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(find.text('Hudud pasporti'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      // Ssenariylar
      await openTab(tester, 'Ssenariylar');
      await tester.pumpAndSettle();
      if (size.width > 900) {
        expect(find.text('Barcha ssenariylar'), findsOneWidget);
      }
      await tester.tap(find.text("Og'ir ssenariy"));
      await tester.pumpAndSettle();

      // Metodika
      await openTab(tester, 'Metodika');
      await tester.pumpAndSettle();
      final methodScroll = find.byWidget(
        tester.widget<Scrollable>(
          find
              .ancestor(
                of: find.text("Ma'lumotdan prognozgacha"),
                matching: find.byType(Scrollable),
              )
              .first,
        ),
      );
      await tester.dragUntilVisible(
        find.text('Cheklovlar'),
        methodScroll,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cheklovlar'), findsOneWidget);

      // AI tahlilchi (internetsiz — faqat ekran va tavsiya savollari)
      await openTab(tester, 'AI tahlil');
      await tester.pumpAndSettle();
      expect(find.text("Ma'lumotlardan so'rang"), findsWidgets);
      expect(
        find.text('Model prognozlari qanchalik ishonchli?'),
        findsOneWidget,
      );

      // Til almashtirish: bo'lim saqlanadi, matnlar va hudud nomlari tarjima qilinadi
      addTearDown(() => setLang(Lang.uz));
      await switchLang(tester, 'EN');
      await tester.pumpAndSettle();
      expect(find.text('Ask the data'), findsWidgets);
      await openTab(tester, 'Regions');
      await tester.pumpAndSettle();
      expect(find.text('Namangan Region'), findsWidgets);
      await switchLang(tester, 'RU');
      await tester.pumpAndSettle();
      expect(find.text('Наманганская область'), findsWidgets);

      // Rus va ingliz tillarida har bir bo'lim to'liq chiziladi (matn sig'ishi tekshiriladi)
      for (final (code, tabs, region) in [
        (
          'UZ',
          ['Monitoring', 'Hududlar', 'Ssenariylar', 'Metodika', 'AI tahlil'],
          'Namangan viloyati',
        ),
        (
          'RU',
          ['Мониторинг', 'Регионы', 'Сценарии', 'Методика', 'AI-анализ'],
          'Наманганская область',
        ),
        (
          'EN',
          ['Monitoring', 'Regions', 'Scenarios', 'Methodology', 'AI analysis'],
          'Namangan Region',
        ),
      ]) {
        await switchLang(tester, code);
        await tester.pumpAndSettle();
        for (final tab in tabs) {
          await openTab(tester, tab);
          await tester.pumpAndSettle();
          final list = find.byType(Scrollable);
          for (var k = 0; k < 12 && list.evaluate().isNotEmpty; k++) {
            await tester.drag(list.first, const Offset(0, -600));
            await tester.pump();
          }
          await tester.pumpAndSettle();
        }
        await openTab(tester, tabs[1]);
        await tester.pumpAndSettle();
        final item = find
            .descendant(
              of: find.byType(RegionsScreen),
              matching: find.text(region),
            )
            .first;
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
        for (var k = 0; k < 12; k++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -600));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }

      await switchLang(tester, 'UZ');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(find.text('Namangan viloyati'), findsWidgets);
    });
  }
}

/// Open-Meteo javobiga o'xshash sun'iy ob-havo (30 kun ortga + 16 kun, 48 soat).
Map<String, dynamic> _fakeWeather(double lat) {
  final start = DateTime(2026, 11, 15);
  final days = List.generate(46, (i) => start.add(Duration(days: i)));
  String d(DateTime t) => t.toIso8601String().substring(0, 10);
  return {
    'current': {
      'temperature_2m': 44 - lat,
      'apparent_temperature': 40 - lat,
      'relative_humidity_2m': 60,
      'wind_speed_10m': 7.5,
      'wind_direction_10m': 120,
      'wind_gusts_10m': 15,
      'weather_code': 2,
      'is_day': 1,
      'cloud_cover': 50,
      'surface_pressure': 970.0,
    },
    'daily': {
      'time': [for (final t in days) d(t)],
      'weather_code': [
        for (var i = 0; i < 46; i++) [0, 2, 3, 61, 71][i % 5],
      ],
      'precipitation_sum': [
        for (var i = 0; i < 46; i++) i % 4 == 0 ? 2.5 : 0.0,
      ],
      'precipitation_probability_max': [
        for (var i = 0; i < 46; i++) (i * 7) % 100,
      ],
      'et0_fao_evapotranspiration': [for (var i = 0; i < 46; i++) 1.2],
      'temperature_2m_max': [for (var i = 0; i < 46; i++) 8.0 + i % 6],
      'temperature_2m_min': [for (var i = 0; i < 46; i++) -4.0 + i % 5],
      'wind_speed_10m_max': [for (var i = 0; i < 46; i++) 10.0],
      'uv_index_max': [for (var i = 0; i < 46; i++) 2.5],
      'sunrise': [for (final t in days) '${d(t)}T07:50'],
      'sunset': [for (final t in days) '${d(t)}T17:20'],
    },
    'hourly': {
      'time': [
        for (var h = 0; h < 48; h++)
          DateTime(2026, 12, 15, 9 + h).toIso8601String().substring(0, 16),
      ],
      'temperature_2m': [for (var h = 0; h < 48; h++) -3.0 + (h % 24) / 3],
      'precipitation_probability': [for (var h = 0; h < 48; h++) h % 5 * 10],
      'precipitation': [for (var h = 0; h < 48; h++) 0.0],
      'soil_moisture_3_to_9cm': [for (var h = 0; h < 48; h++) 0.31],
    },
  };
}

/// Bo'limni ochish: telefonda pastki menyu (yorliq yashirin bo'lishi mumkin), kompyuterda yon panel.
Future<void> openTab(WidgetTester tester, String name) async {
  final bubble = find.byKey(const Key('weather-bubble'));
  if (name == 'Ob-havo' && bubble.evaluate().isNotEmpty) {
    return tester.tap(bubble);
  }
  final nav = find.widgetWithText(NavigationDestination, name);
  await tester.tap(nav.evaluate().isNotEmpty ? nav : find.text(name).last);
}

/// Tilni almashtirish: kompyuterda segmentli tanlagich, telefonda menyu.
Future<void> switchLang(WidgetTester tester, String code) async {
  final id = code.toLowerCase();
  final segment = find.byKey(Key('lang-$id'));
  if (segment.evaluate().isNotEmpty) return tester.tap(segment);
  await tester.tap(find.byKey(const Key('lang-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('lang-item-$id')));
}
