import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Open-Meteo (bepul, kalitsiz) orqali jonli ob-havo: joriy holat, so'nggi 30 kunlik
/// yog'in va bug'lanish (FAO-56 ET0) hamda 7 kunlik prognoz.
class LiveWeather {
  LiveWeather(this.byRegion, this.fetchedAt);

  final Map<String, RegionWeather> byRegion;
  final DateTime fetchedAt;
}

class RegionWeather {
  RegionWeather({
    required this.temp,
    required this.humidity,
    required this.wind,
    required this.code,
    required this.past,
    required this.next,
  });

  final double temp, humidity, wind;
  final int code;
  final List<DayWeather> past; // so'nggi 30 kun
  final List<DayWeather> next; // bugun + 6 kun

  double get precip30 => past.fold(0, (s, d) => s + d.precip);
  double get et030 => past.fold(0, (s, d) => s + d.et0);

  /// So'nggi 30 kunlik suv balansi: yog'in − bug'lanish, mm.
  double get balance30 => precip30 - et030;
  double get precipNext => next.fold(0, (s, d) => s + d.precip);
}

class DayWeather {
  DayWeather(this.date, this.precip, this.et0, this.tMax, this.tMin);

  final DateTime date;
  final double precip, et0, tMax, tMin;
}

const _pastDays = 30;

Future<LiveWeather> fetchLiveWeather(List<Region> regions, {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': regions.map((r) => r.lat).join(','),
      'longitude': regions.map((r) => r.lon).join(','),
      'current': 'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
      'daily': 'precipitation_sum,et0_fao_evapotranspiration,temperature_2m_max,'
          'temperature_2m_min',
      'past_days': '$_pastDays',
      'forecast_days': '7',
      'timezone': 'Asia/Tashkent',
    });
    final r = await c.get(uri).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw Exception('Open-Meteo: ${r.statusCode}');
    final list = jsonDecode(r.body) as List;
    final out = <String, RegionWeather>{};
    for (var i = 0; i < regions.length; i++) {
      out[regions[i].id] = _parse(list[i] as Map<String, dynamic>);
    }
    return LiveWeather(out, DateTime.now());
  } finally {
    if (client == null) c.close();
  }
}

double _n(dynamic v) => v == null ? 0 : (v as num).toDouble();

RegionWeather _parse(Map<String, dynamic> j) {
  final cur = j['current'] as Map<String, dynamic>;
  final d = j['daily'] as Map<String, dynamic>;
  final days = [
    for (var i = 0; i < (d['time'] as List).length; i++)
      DayWeather(
        DateTime.parse(d['time'][i] as String),
        _n(d['precipitation_sum'][i]),
        _n(d['et0_fao_evapotranspiration'][i]),
        _n(d['temperature_2m_max'][i]),
        _n(d['temperature_2m_min'][i]),
      ),
  ];
  return RegionWeather(
    temp: _n(cur['temperature_2m']),
    humidity: _n(cur['relative_humidity_2m']),
    wind: _n(cur['wind_speed_10m']),
    code: (cur['weather_code'] as num?)?.toInt() ?? 0,
    past: days.take(_pastDays).toList(),
    next: days.skip(_pastDays).toList(),
  );
}

/// WMO ob-havo kodlari (qisqa o'zbekcha tavsif).
String weatherText(int code) => switch (code) {
      0 => 'Ochiq osmon',
      1 || 2 => 'Qisman bulutli',
      3 => 'Bulutli',
      45 || 48 => 'Tuman',
      >= 51 && <= 57 => 'Mayda yomg\'ir',
      >= 61 && <= 67 => 'Yomg\'ir',
      >= 71 && <= 77 => 'Qor',
      >= 80 && <= 82 => 'Jala',
      85 || 86 => 'Qor yog\'ishi',
      >= 95 => 'Momaqaldiroq',
      _ => '—',
    };
