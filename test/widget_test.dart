import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:water_problem/data/ai_client.dart';
import 'package:water_problem/data/analytics.dart';
import 'package:water_problem/data/app_state.dart';
import 'package:water_problem/data/geo.dart';
import 'package:water_problem/data/models.dart';
import 'package:water_problem/data/repository.dart';
import 'package:water_problem/main.dart';

AppData _load() => AppData.fromJson(
    jsonDecode(File('assets/data/app_data.json').readAsStringSync()) as Map<String, dynamic>);

UzGeo _geo() => UzGeo.parse(File('assets/geo/uz_regions.json').readAsStringSync());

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
        expect(r.scenarios,
            hasLength(data.meta.scenarioDt.length * data.meta.scenarioDp.length),
            reason: r.name);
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
          final shares = [for (final dt in data.meta.scenarioDt) r.scenario(dt, dp).deficitShare];
          for (var i = 1; i < shares.length; i++) {
            expect(shares[i], greaterThanOrEqualTo(shares[i - 1]), reason: '${r.name} dp=$dp');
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
    http.Client mock(Map<String, Object> body, {int status = 200}) => MockClient(
        (_) async => http.Response(jsonEncode(body), status,
            headers: {'content-type': 'application/json; charset=utf-8'}));

    test("mavzudan tashqari javob belgilanadi, tarixga qo'shilmaydi", () async {
      final r = await askAi([ChatMessage(true, 'Palov retsepti?')], '',
          client: mock({'answer': 'Faqat BMI mavzusida...', 'offTopic': true}));
      expect(r.offTopic, isTrue);
      final h = [ChatMessage(false, r.text, offTopic: r.offTopic)];
      expect(h.where((m) => !m.offTopic), isEmpty);
    });

    test("oddiy javob va server xatosi", () async {
      final ok = await askAi([ChatMessage(true, 'STI-12 nima?')], '',
          client: mock({'answer': "STI-12 — ..."}));
      expect(ok.offTopic, isFalse);
      expect(
          askAi([ChatMessage(true, 'x')], '', client: mock({'error': 'band'}, status: 502)),
          throwsA(isA<AiException>()));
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

      final state = AppState(LoadedData(_load(), DataSource.bundled), _geo(), fetchLive: false);
      await tester.pumpWidget(WaterApp(loader: () async => state));
      await tester.pumpAndSettle();

      expect(find.text('VAQT MASHINASI · 1981 → BUGUN → PROGNOZ'), findsOneWidget);
      if (size.width > 900) expect(find.text('Eng quruq 5 hudud'), findsOneWidget);

      // Monitoring sahifasini oxirigacha aylantirish
      await tester.drag(find.byType(ListView).first, const Offset(0, -4000));
      await tester.pumpAndSettle();

      // Hududlar
      await tester.tap(find.text('Hududlar').last);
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
      await tester.tap(find.text('Ssenariylar').last);
      await tester.pumpAndSettle();
      if (size.width > 900) expect(find.text('Barcha ssenariylar'), findsOneWidget);
      await tester.tap(find.text("Og'ir ssenariy"));
      await tester.pumpAndSettle();

      // Metodika
      await tester.tap(find.text('Metodika').last);
      await tester.pumpAndSettle();
      final methodScroll = find.byWidget(tester.widget<Scrollable>(find
          .ancestor(of: find.text("Ma'lumotdan prognozgacha"), matching: find.byType(Scrollable))
          .first));
      await tester.dragUntilVisible(find.text('Cheklovlar'), methodScroll, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Cheklovlar'), findsOneWidget);

      // AI tahlilchi (internetsiz — faqat ekran va tavsiya savollari)
      await tester.tap(find.text('AI tahlil').last);
      await tester.pumpAndSettle();
      expect(find.text("Ma'lumotlardan so'rang"), findsWidgets);
      expect(find.byType(ActionChip), findsWidgets);
    });
  }
}
