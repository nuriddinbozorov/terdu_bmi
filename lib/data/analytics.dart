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
