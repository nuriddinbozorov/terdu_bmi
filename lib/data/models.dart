import '../i18n/i18n.dart';

// Ilova ma'lumotlari modellari. Manba: assets/data/app_data.json (ml/04_export.py yaratadi).

double? _d(dynamic v) => v == null ? null : (v as num).toDouble();

/// Suv tanqisligi darajasi (STI-12 bo'yicha, McKee va boshq., 1993).
enum DeficitLevel { normal, moderate, severe }

DeficitLevel levelFromSti(double sti) {
  if (sti <= -1.5) return DeficitLevel.severe;
  if (sti <= -1.0) return DeficitLevel.moderate;
  return DeficitLevel.normal;
}

DeficitLevel _levelFromString(String s) => switch (s) {
  'kuchli' => DeficitLevel.severe,
  "o'rtacha" => DeficitLevel.moderate,
  _ => DeficitLevel.normal,
};

class AppData {
  AppData({
    required this.meta,
    required this.metrics,
    required this.retroSummary,
    required this.importance,
    required this.regions,
  });

  factory AppData.fromJson(Map<String, dynamic> j) => AppData(
    meta: Meta.fromJson(j['meta']),
    metrics: [for (final m in j['metrics']) Metric.fromJson(m)],
    retroSummary: RetroSummary.fromJson(j['retro_summary']),
    importance: [for (final i in j['importance']) Importance.fromJson(i)],
    regions: [for (final r in j['regions']) Region.fromJson(r)],
  );

  final Meta meta;
  final List<Metric> metrics;
  final RetroSummary retroSummary;
  final List<Importance> importance;
  final List<Region> regions;
}

class Meta {
  Meta({
    required this.generated,
    required this.source,
    required this.dataFrom,
    required this.dataTo,
    required this.basePeriod,
    required this.testPeriod,
    required this.scenarioPeriod,
    required this.scenarioDt,
    required this.scenarioDp,
  });

  factory Meta.fromJson(Map<String, dynamic> j) => Meta(
    generated: j['generated'],
    source: j['source'],
    dataFrom: j['data_from'],
    dataTo: j['data_to'],
    basePeriod: j['base_period'],
    testPeriod: j['test_period'],
    scenarioPeriod: j['scenario_period'],
    scenarioDt: [for (final v in j['scenario_dt']) (v as num).toDouble()],
    scenarioDp: [for (final v in j['scenario_dp']) (v as num).toInt()],
  );

  final String generated,
      source,
      dataFrom,
      dataTo,
      basePeriod,
      testPeriod,
      scenarioPeriod;
  final List<double> scenarioDt;
  final List<int> scenarioDp;
}

class Metric {
  Metric({
    required this.h,
    required this.model,
    this.r2,
    this.mae,
    this.levelAcc,
  });

  factory Metric.fromJson(Map<String, dynamic> j) => Metric(
    h: j['h'],
    model: j['model'],
    r2: _d(j['r2']),
    mae: _d(j['mae']),
    levelAcc: _d(j['level_acc']),
  );

  final int h;
  final String model; // persistence | climatology | linear | rf
  final double? r2, mae, levelAcc;
}

class RetroSummary {
  RetroSummary({
    required this.maeRf,
    required this.maePersistence,
    required this.coverage,
  });

  factory RetroSummary.fromJson(Map<String, dynamic> j) => RetroSummary(
    maeRf: _d(j['mae_rf'])!,
    maePersistence: _d(j['mae_persistence'])!,
    coverage: _d(j['coverage'])!,
  );

  final double maeRf, maePersistence, coverage;
}

class Importance {
  Importance({
    required this.feature,
    required this.rawName,
    required this.value,
  });

  factory Importance.fromJson(Map<String, dynamic> j) => Importance(
    feature: j['feature'],
    rawName: j['name'],
    value: _d(j['value'])!,
  );

  final String feature, rawName;

  /// Belgining nomi joriy tilda.
  String get name => featureName(feature, rawName);
  final double value;
}

class Region {
  Region({
    required this.id,
    required this.rawName,
    required this.lat,
    required this.lon,
    required this.current,
    required this.history,
    required this.annual,
    required this.forecast,
    required this.retro,
    required this.scenarios,
  });

  factory Region.fromJson(Map<String, dynamic> j) {
    final h = j['history'];
    final startYear = h['start_year'] as int;
    final startMonth = h['start_month'] as int;
    final values = h['sti'] as List;
    return Region(
      id: j['id'],
      rawName: j['name'],
      lat: _d(j['lat'])!,
      lon: _d(j['lon'])!,
      current: MonthValue(
        year: j['current']['year'],
        month: j['current']['month'],
        sti: _d(j['current']['sti'])!,
      ),
      history: [
        for (var i = 0; i < values.length; i++)
          if (values[i] != null)
            MonthValue(
              year: startYear + (startMonth - 1 + i) ~/ 12,
              month: (startMonth - 1 + i) % 12 + 1,
              sti: _d(values[i])!,
            ),
      ],
      annual: [for (final a in j['annual']) AnnualValue.fromJson(a)],
      forecast: [for (final f in j['forecast']) ForecastPoint.fromJson(f)],
      retro: [for (final r in j['retro']) RetroPoint.fromJson(r)],
      scenarios: [for (final s in j['scenarios']) Scenario.fromJson(s)],
    );
  }

  final String id, rawName;

  /// Hududning to'liq nomi joriy tilda.
  String get name => regionName(id, rawName);

  /// Qisqa nomi ("Andijon viloyati" -> "Andijon").
  String get shortName =>
      regionShortName(id) ??
      rawName.replaceAll(' viloyati', '').replaceAll(' Respublikasi', '');
  final double lat, lon;
  final MonthValue current;
  final List<MonthValue> history;
  final List<AnnualValue> annual;
  final List<ForecastPoint> forecast;
  final List<RetroPoint> retro;
  final List<Scenario> scenarios;

  DeficitLevel get level => levelFromSti(current.sti);

  Scenario scenario(double dt, int dp) =>
      scenarios.firstWhere((s) => s.dt == dt && s.dp == dp);
}

class MonthValue {
  MonthValue({required this.year, required this.month, required this.sti});

  final int year, month;
  final double sti;

  /// Grafik uchun x koordinatasi (masalan, 2026.75 = 2026-yil oktabr).
  double get x => year + (month - 1) / 12;
}

class AnnualValue {
  AnnualValue({
    required this.year,
    required this.precip,
    required this.pet,
    required this.t,
  });

  factory AnnualValue.fromJson(Map<String, dynamic> j) => AnnualValue(
    year: j['year'],
    precip: _d(j['precip'])!,
    pet: _d(j['pet'])!,
    t: _d(j['t'])!,
  );

  final int year;
  final double precip, pet, t;
}

class ForecastPoint {
  ForecastPoint({
    required this.h,
    required this.year,
    required this.month,
    required this.sti,
    required this.p10,
    required this.p90,
    required this.level,
    required this.reliable,
  });

  factory ForecastPoint.fromJson(Map<String, dynamic> j) => ForecastPoint(
    h: j['h'],
    year: j['year'],
    month: j['month'],
    sti: _d(j['sti'])!,
    p10: _d(j['p10'])!,
    p90: _d(j['p90'])!,
    level: _levelFromString(j['level']),
    reliable: j['reliable'],
  );

  final int h, year, month;
  final double sti, p10, p90;
  final DeficitLevel level;
  final bool reliable;

  double get x => year + (month - 1) / 12;
}

class RetroPoint {
  RetroPoint({
    required this.month,
    required this.pred,
    required this.p10,
    required this.p90,
    required this.actual,
  });

  factory RetroPoint.fromJson(Map<String, dynamic> j) => RetroPoint(
    month: j['month'],
    pred: _d(j['pred'])!,
    p10: _d(j['p10'])!,
    p90: _d(j['p90'])!,
    actual: _d(j['actual'])!,
  );

  final int month;
  final double pred, p10, p90, actual;
}

class Scenario {
  Scenario({
    required this.dt,
    required this.dp,
    required this.sti,
    required this.deficitShare,
    required this.severeShare,
    required this.precip,
    required this.pet,
  });

  factory Scenario.fromJson(Map<String, dynamic> j) => Scenario(
    dt: _d(j['dt'])!,
    dp: (j['dp'] as num).toInt(),
    sti: _d(j['sti'])!,
    deficitShare: _d(j['deficit_share'])!,
    severeShare: _d(j['severe_share'])!,
    precip: _d(j['precip'])!,
    pet: _d(j['pet'])!,
  );

  final double dt;
  final int dp;
  final double sti, deficitShare, severeShare, precip, pet;
}
