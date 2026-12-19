import 'dart:math' as math;

import 'models.dart';

/// Vaqt shkalasidagi bitta oy: tarixiy (kuzatilgan) yoki prognoz.
class TimePoint {
  const TimePoint(this.year, this.month, {this.isForecast = false});

  final int year, month;
  final bool isForecast;
}

extension AppDataAnalytics on AppData {
  /// Barcha hududlar uchun umumiy vaqt shkalasi: tarix + 6 oylik prognoz.
  List<TimePoint> get timeline {
    final r = regions.first;
    return [
      for (final m in r.history) TimePoint(m.year, m.month),
      for (final f in r.forecast) TimePoint(f.year, f.month, isForecast: true),
    ];
  }

  int get historyLength => regions.first.history.length;

  /// Mamlakat bo'yicha o'rtacha STI-12 (vaqt shkalasidagi indeks bo'yicha).
  double nationalAt(int i) =>
      regions.map((r) => r.valueAt(i)).reduce((a, b) => a + b) / regions.length;

  List<double> get nationalSeries => [
    for (var i = 0; i < timeline.length; i++) nationalAt(i),
  ];

  Region region(String id) => regions.firstWhere((r) => r.id == id);
}

extension RegionAnalytics on Region {
  /// Vaqt shkalasi indeksi bo'yicha qiymat (tarix yoki prognoz).
  double valueAt(int i) =>
      i < history.length ? history[i].sti : forecast[i - history.length].sti;

  /// Berilgan yillar oralig'idagi o'rtacha STI-12.
  double meanSti(int fromYear, int toYear) {
    final v = history
        .where((m) => m.year >= fromYear && m.year <= toYear)
        .map((m) => m.sti);
    return v.reduce((a, b) => a + b) / v.length;
  }

  /// Berilgan yillar oralig'ida tanqislik (STI ≤ −1) kuzatilgan oylar ulushi, %.
  double deficitShare(int fromYear, int toYear) {
    final v = history
        .where((m) => m.year >= fromYear && m.year <= toYear)
        .toList();
    return v.where((m) => m.sti <= -1).length / v.length * 100;
  }

  double get meanPrecip =>
      annual.map((a) => a.precip).reduce((a, b) => a + b) / annual.length;
  double get meanPet =>
      annual.map((a) => a.pet).reduce((a, b) => a + b) / annual.length;

  /// Eng quruq oy (tarixdagi eng past STI-12).
  MonthValue get driest => history.reduce((a, b) => a.sti <= b.sti ? a : b);

  List<double> lastMonths(int n) => [
    for (final m in history.sublist(history.length - n)) m.sti,
  ];
}

/// Yillik yig'indilar to'liq bo'lgan birinchi yil (1981-yildan faqat dekabr bor).
const firstFullYear = 1982;

/// Me'yor (bazaviy) davri: 1981–2010; yillik qiymatlar uchun 1982–2010.
const normFrom = firstFullYear, normTo = 2010;

/// Bir yoki bir necha yil bo'yicha qisqa xulosa (hudud yoki mamlakat).
class YearsSummary {
  const YearsSummary({
    required this.from,
    required this.to,
    required this.sti,
    required this.deficitShare,
    this.precip,
    this.pet,
    this.t,
    required this.normPrecip,
    required this.normPet,
    required this.normT,
  });

  final int from, to;
  final double sti, deficitShare;

  /// Yillik yig'indilar (o'rtacha, mm/yil, °C); oraliqda to'liq yil bo'lmasa — null.
  final double? precip, pet, t;
  final double normPrecip, normPet, normT;

  double? get precipAnomaly =>
      precip == null ? null : (precip! / normPrecip - 1) * 100;
  double? get petAnomaly => pet == null ? null : (pet! / normPet - 1) * 100;
  double? get tAnomaly => t == null ? null : t! - normT;
}

double _mean(Iterable<double> v) =>
    v.isEmpty ? double.nan : v.reduce((a, b) => a + b) / v.length;

extension RegionYears on Region {
  Iterable<AnnualValue> annualIn(int from, int to) => annual.where(
    (a) => a.year >= math.max(from, firstFullYear) && a.year <= to,
  );

  YearsSummary years(int from, int to) {
    final a = annualIn(from, to).toList();
    final norm = annualIn(normFrom, normTo).toList();
    final months = history
        .where((m) => m.year >= from && m.year <= to)
        .toList();
    return YearsSummary(
      from: from,
      to: to,
      sti: _mean(months.map((m) => m.sti)),
      deficitShare: months.isEmpty
          ? 0
          : months.where((m) => m.sti <= -1).length / months.length * 100,
      precip: a.isEmpty ? null : _mean(a.map((e) => e.precip)),
      pet: a.isEmpty ? null : _mean(a.map((e) => e.pet)),
      t: a.isEmpty ? null : _mean(a.map((e) => e.t)),
      normPrecip: _mean(norm.map((e) => e.precip)),
      normPet: _mean(norm.map((e) => e.pet)),
      normT: _mean(norm.map((e) => e.t)),
    );
  }
}

extension NationalYears on AppData {
  /// Kuzatuv mavjud bo'lgan yillar oralig'i.
  int get firstYear => firstFullYear;
  int get lastYear => regions.first.history.last.year;

  /// Yillik yig'indilar mavjud oxirgi yil.
  int get lastAnnualYear => regions.first.annual.last.year;

  /// Mamlakat bo'yicha xulosa — hududlarning oddiy o'rtachasi (xaritadagi kabi).
  YearsSummary years(int from, int to) {
    final s = [for (final r in regions) r.years(from, to)];
    double? m(double? Function(YearsSummary) f) =>
        s.first.precip == null ? null : _mean(s.map((e) => f(e)!));
    return YearsSummary(
      from: from,
      to: to,
      sti: _mean(s.map((e) => e.sti)),
      deficitShare: _mean(s.map((e) => e.deficitShare)),
      precip: m((e) => e.precip),
      pet: m((e) => e.pet),
      t: m((e) => e.t),
      normPrecip: _mean(s.map((e) => e.normPrecip)),
      normPet: _mean(s.map((e) => e.normPet)),
      normT: _mean(s.map((e) => e.normT)),
    );
  }

  /// Mamlakat bo'yicha yillik yog'in (mm), [firstFullYear] dan boshlab.
  List<(int, double)> get nationalAnnualPrecip => [
    for (var y = firstFullYear; y <= lastAnnualYear; y++)
      (
        y,
        _mean(
          regions.map((r) => r.annual.firstWhere((a) => a.year == y).precip),
        ),
      ),
  ];

  /// Vaqt shkalasida berilgan yilning so'nggi kuzatilgan oyi (dekabr yoki oxirgi oy).
  int indexOfYearEnd(int year) {
    final h = regions.first.history;
    final i = h.lastIndexWhere((m) => m.year == year);
    return i < 0 ? h.length - 1 : i;
  }
}
