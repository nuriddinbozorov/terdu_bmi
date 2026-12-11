import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_problem/data/models.dart';
import 'package:water_problem/main.dart';

AppData _load() => AppData.fromJson(
    jsonDecode(File('assets/data/app_data.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  group('Tanqislik darajasi', () {
    test('chegaralar to\'g\'ri', () {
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

    test('14 hudud va to\'liq bo\'limlar', () {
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

    test('prognoz oralig\'i prognozni o\'z ichiga oladi', () {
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

    test('tarix oxiri hozirgi holat bilan bir xil', () {
      for (final r in data.regions) {
        final last = r.history.last;
        expect((last.year, last.month), (r.current.year, r.current.month));
      }
    });
  });

  // Kompyuter (veb) va telefon o'lchamlarida: ekranlar ochiladi, element chiqib ketmaydi
  for (final (name, size) in [
    ('kompyuter', const Size(1280, 2400)),
    ('telefon', const Size(390, 844)),
  ]) {
    testWidgets('ilova ochiladi va ekranlar almashadi ($name)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final data = _load();
      await tester.pumpWidget(WaterApp(loader: () async => data));
      await tester.pumpAndSettle();

      expect(find.textContaining('Hozirgi holat'), findsOneWidget);
      expect(find.text('Namangan viloyati'), findsWidgets);

      // Hudud sahifasi
      // .last — hudud kartasi (.first — ogohlantirish kartasidagi matn)
      await tester.tap(find.text('Namangan viloyati').last);
      await tester.pumpAndSettle();
      expect(find.text('Prognoz jadvali'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ssenariy'));
      await tester.pumpAndSettle();
      expect(find.text('Tanqislik oylari ulushi'), findsOneWidget);

      await tester.tap(find.text('Model'));
      await tester.pumpAndSettle();
      expect(find.text('Qaysi omillar muhim?'), findsOneWidget);
    });
  }
}
