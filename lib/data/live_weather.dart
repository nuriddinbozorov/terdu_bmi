import 'dart:convert';

import 'package:http/http.dart' as http;

import '../i18n/i18n.dart';
import 'models.dart';

/// Open-Meteo (bepul, kalitsiz) orqali jonli ob-havo: joriy holat, 48 soatlik va 16 kunlik
/// prognoz, so'nggi 30 kunlik yog'in va bug'lanish (FAO-56 ET0), tuproq namligi.
class LiveWeather {
  LiveWeather(this.byRegion, this.fetchedAt);

  final Map<String, RegionWeather> byRegion;
  final DateTime fetchedAt;
}

class RegionWeather {
  RegionWeather({
    required this.temp,
    required this.feels,
    required this.humidity,
    required this.wind,
    required this.windDir,
    required this.gusts,
    required this.code,
    required this.isDay,
    required this.cloud,
    required this.pressure,
    required this.soil,
    required this.past,
    required this.next,
    required this.hours,
  });

  final double temp, feels, humidity, wind, windDir, gusts, cloud, pressure;

  /// Tuproq namligi (3–9 sm qatlam), m³/m³; nuqta uchun ma'lumot bo'lmasa — null.
  final double? soil;
  final int code;
  final bool isDay;
  final List<DayWeather> past; // so'nggi 30 kun
  final List<DayWeather> next; // bugun + 15 kun
  final List<HourWeather> hours; // keyingi 48 soat

  DayWeather get today => next.first;
  Iterable<DayWeather> get week => next.take(7);

  double get precip30 => past.fold(0, (s, d) => s + d.precip);
  double get et030 => past.fold(0, (s, d) => s + d.et0);

  /// So'nggi 30 kunlik suv balansi: yog'in − bug'lanish, mm.
  double get balance30 => precip30 - et030;
  double get precipNext => week.fold(0, (s, d) => s + d.precip);
  double get et0Next => week.fold(0, (s, d) => s + d.et0);
  double get precip16 => next.fold(0, (s, d) => s + d.precip);
  double get et016 => next.fold(0, (s, d) => s + d.et0);
  double get balance16 => precip16 - et016;

  /// Yog'insiz kunlar soni (so'nggi 30 kunda, < 1 mm).
  int get dryDays30 => past.where((d) => d.precip < 1).length;
}

class DayWeather {
  DayWeather(
    this.date,
    this.precip,
    this.et0,
    this.tMax,
    this.tMin, {
    this.code = 0,
    this.precipProb = 0,
    this.windMax = 0,
    this.uv = 0,
    this.sunrise,
    this.sunset,
  });

  final DateTime date;
  final double precip, et0, tMax, tMin, windMax, uv;
  final int code, precipProb;
  final DateTime? sunrise, sunset;
}

class HourWeather {
  HourWeather(this.time, this.temp, this.precipProb, this.precip);

  final DateTime time;
  final double temp, precip;
  final int precipProb;
}

const _pastDays = 30;

Future<LiveWeather> fetchLiveWeather(
  List<Region> regions, {
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': regions.map((r) => r.lat).join(','),
      'longitude': regions.map((r) => r.lon).join(','),
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,'
          'wind_direction_10m,wind_gusts_10m,weather_code,is_day,cloud_cover,surface_pressure',
      'hourly': 'temperature_2m,precipitation_probability,precipitation,soil_moisture_3_to_9cm',
      'daily':
          'weather_code,precipitation_sum,precipitation_probability_max,'
          'et0_fao_evapotranspiration,temperature_2m_max,temperature_2m_min,'
          'wind_speed_10m_max,uv_index_max,sunrise,sunset',
      'past_days': '$_pastDays',
      'forecast_days': '16',
      'past_hours': '0',
      'forecast_hours': '48',
      'timezone': 'Asia/Tashkent',
    });
    final r = await c.get(uri).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw Exception('Open-Meteo: ${r.statusCode}');
    final list = jsonDecode(r.body) as List;
    final out = <String, RegionWeather>{};
    for (var i = 0; i < regions.length; i++) {
      out[regions[i].id] = parseRegionWeather(list[i] as Map<String, dynamic>);
    }
    return LiveWeather(out, DateTime.now());
  } finally {
    if (client == null) c.close();
  }
}

double _n(dynamic v) => v == null ? 0 : (v as num).toDouble();
int _i(dynamic v) => v == null ? 0 : (v as num).round();
DateTime? _t(dynamic v) => v == null ? null : DateTime.tryParse(v as String);

RegionWeather parseRegionWeather(Map<String, dynamic> j) {
  final cur = j['current'] as Map<String, dynamic>;
  final d = j['daily'] as Map<String, dynamic>;
  List<dynamic> col(Map<String, dynamic> m, String k) =>
      (m[k] as List?) ?? const [];
  dynamic at(List<dynamic> l, int i) => i < l.length ? l[i] : null;

  final dt = col(d, 'time');
  final days = [
    for (var i = 0; i < dt.length; i++)
      // prognozning oxirgi kuni ba'zan to'liq emas (null) — tashlab yuboriladi
      if (at(col(d, 'temperature_2m_max'), i) != null)
        DayWeather(
          DateTime.parse(dt[i] as String),
          _n(at(col(d, 'precipitation_sum'), i)),
          _n(at(col(d, 'et0_fao_evapotranspiration'), i)),
          _n(at(col(d, 'temperature_2m_max'), i)),
          _n(at(col(d, 'temperature_2m_min'), i)),
          code: _i(at(col(d, 'weather_code'), i)),
          precipProb: _i(at(col(d, 'precipitation_probability_max'), i)),
          windMax: _n(at(col(d, 'wind_speed_10m_max'), i)),
          uv: _n(at(col(d, 'uv_index_max'), i)),
          sunrise: _t(at(col(d, 'sunrise'), i)),
          sunset: _t(at(col(d, 'sunset'), i)),
        ),
  ];

  final h = (j['hourly'] as Map<String, dynamic>?) ?? const {};
  final ht = col(h, 'time');
  final hours = [
    for (var i = 0; i < ht.length; i++)
      HourWeather(
        DateTime.parse(ht[i] as String),
        _n(at(col(h, 'temperature_2m'), i)),
        _i(at(col(h, 'precipitation_probability'), i)),
        _n(at(col(h, 'precipitation'), i)),
      ),
  ];
  final soil = col(h, 'soil_moisture_3_to_9cm');

  return RegionWeather(
    temp: _n(cur['temperature_2m']),
    feels: _n(cur['apparent_temperature'] ?? cur['temperature_2m']),
    humidity: _n(cur['relative_humidity_2m']),
    wind: _n(cur['wind_speed_10m']),
    windDir: _n(cur['wind_direction_10m']),
    gusts: _n(cur['wind_gusts_10m']),
    code: _i(cur['weather_code']),
    isDay: (cur['is_day'] ?? 1) == 1,
    cloud: _n(cur['cloud_cover']),
    pressure: _n(cur['surface_pressure']),
    soil: soil.isEmpty || soil.first == null ? null : _n(soil.first),
    past: days.take(_pastDays).toList(),
    next: days.skip(_pastDays).toList(),
    hours: hours,
  );
}

/// WMO ob-havo kodlari (qisqa tavsif, joriy tilda).
String weatherText(int code) => switch (code) {
  0 => t('Ochiq osmon', 'Ясно', 'Clear sky'),
  1 => t('Asosan ochiq', 'Преимущественно ясно', 'Mainly clear'),
  2 => t('Qisman bulutli', 'Переменная облачность', 'Partly cloudy'),
  3 => t('Bulutli', 'Облачно', 'Cloudy'),
  45 || 48 => t('Tuman', 'Туман', 'Fog'),
  >= 51 && <= 57 => t('Mayda yomg\'ir', 'Морось', 'Drizzle'),
  >= 61 && <= 67 => t('Yomg\'ir', 'Дождь', 'Rain'),
  >= 71 && <= 77 => t('Qor', 'Снег', 'Snow'),
  >= 80 && <= 82 => t('Jala', 'Ливень', 'Showers'),
  85 || 86 => t('Qor yog\'ishi', 'Снегопад', 'Snow showers'),
  >= 95 => t('Momaqaldiroq', 'Гроза', 'Thunderstorm'),
  _ => '—',
};

/// Ob-havo turi (ikonka va fon tanlash uchun).
enum Sky { clear, partly, cloudy, fog, drizzle, rain, snow, storm }

Sky skyOf(int code) => switch (code) {
  0 || 1 => Sky.clear,
  2 => Sky.partly,
  3 => Sky.cloudy,
  45 || 48 => Sky.fog,
  >= 51 && <= 57 => Sky.drizzle,
  >= 61 && <= 67 || >= 80 && <= 82 => Sky.rain,
  >= 71 && <= 77 || 85 || 86 => Sky.snow,
  >= 95 => Sky.storm,
  _ => Sky.cloudy,
};

/// Shamol yo'nalishi (8 rumb, joriy tilda).
String windDirText(double deg) {
  final names = [
    t('shimol', 'С', 'N'),
    t('shimoli-sharq', 'СВ', 'NE'),
    t('sharq', 'В', 'E'),
    t('janubi-sharq', 'ЮВ', 'SE'),
    t('janub', 'Ю', 'S'),
    t("janubi-g'arb", 'ЮЗ', 'SW'),
    t("g'arb", 'З', 'W'),
    t("shimoli-g'arb", 'СЗ', 'NW'),
  ];
  return names[((deg % 360) / 45).round() % 8];
}

/// UV indeksi darajasi.
String uvText(double uv) => uv < 3
    ? t('past', 'низкий', 'low')
    : uv < 6
    ? t("o'rtacha", 'средний', 'moderate')
    : uv < 8
    ? t('yuqori', 'высокий', 'high')
    : t('juda yuqori', 'очень высокий', 'very high');
