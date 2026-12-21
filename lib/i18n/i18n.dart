// Ko'p tillilik: o'zbek (asosiy), rus va ingliz tillari.
//
// Har bir matn joyida uch tilda yoziladi: t("o'zbekcha", 'русский', 'English').
// Shu tufayli biror tarjima tushib qolishi mumkin emas, kod esa o'qilishi oson.
// Til almashganda butun daraxt qayta chiziladi (holat — tanlangan bo'lim,
// hudud, kiritilgan matn — saqlanib qoladi).

import 'package:flutter/widgets.dart';

import '../platform/lang_store.dart';

enum Lang { uz, ru, en }

extension LangInfo on Lang {
  /// Qisqa kod: UZ / RU / EN (til tanlagichda).
  String get code => name.toUpperCase();

  /// Tilning o'z nomi.
  String get native => switch (this) {
    Lang.uz => "O'zbekcha",
    Lang.ru => 'Русский',
    Lang.en => 'English',
  };
}

/// Joriy til. Boshlang'ich qiymat: havoladagi ?til= (yoki ?lang=), keyin
/// brauzerda saqlangan tanlov, bo'lmasa o'zbek tili.
final ValueNotifier<Lang> langNotifier = ValueNotifier(_initialLang());

Lang get lang => langNotifier.value;

Lang? _parse(String? s) => switch (s?.toLowerCase()) {
  'uz' => Lang.uz,
  'ru' => Lang.ru,
  'en' => Lang.en,
  _ => null,
};

Lang _initialLang() {
  final q = Uri.base.queryParameters;
  return _parse(q['til']) ?? _parse(q['lang']) ?? _parse(loadLang()) ?? Lang.uz;
}

void setLang(Lang l) {
  if (l == langNotifier.value) return;
  saveLang(l.name);
  langNotifier.value = l;
}

/// Matnning joriy tildagi varianti.
String t(String uz, String ru, String en) => switch (langNotifier.value) {
  Lang.uz => uz,
  Lang.ru => ru,
  Lang.en => en,
};

/// Til almashganda butun ilovani qayta chizadi. `const` vidjetlar ham
/// yangilanadi, chunki har bir element majburan "eskirgan" deb belgilanadi.
class LangRebuilder extends StatefulWidget {
  const LangRebuilder({super.key, required this.child});

  final Widget child;

  @override
  State<LangRebuilder> createState() => _LangRebuilderState();
}

class _LangRebuilderState extends State<LangRebuilder> {
  @override
  void initState() {
    super.initState();
    langNotifier.addListener(_onLang);
  }

  @override
  void dispose() {
    langNotifier.removeListener(_onLang);
    super.dispose();
  }

  void _onLang() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    if (mounted) (context as Element).visitChildren(mark);
    setLangDocument(lang.name);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ───────────── Ma'lumotlardan keladigan nomlar ─────────────

/// Hudud nomlari (id bo'yicha).
const _regionNames = <String, (String, String, String)>{
  'andijon': ('Andijon viloyati', 'Андижанская область', 'Andijan Region'),
  'buxoro': ('Buxoro viloyati', 'Бухарская область', 'Bukhara Region'),
  'fargona': ("Farg'ona viloyati", 'Ферганская область', 'Fergana Region'),
  'jizzax': ('Jizzax viloyati', 'Джизакская область', 'Jizzakh Region'),
  'namangan': ('Namangan viloyati', 'Наманганская область', 'Namangan Region'),
  'navoiy': ('Navoiy viloyati', 'Навоийская область', 'Navoi Region'),
  'qashqadaryo': (
    'Qashqadaryo viloyati',
    'Кашкадарьинская область',
    'Kashkadarya Region',
  ),
  'qoraqalpogiston': (
    "Qoraqalpog'iston Respublikasi",
    'Республика Каракалпакстан',
    'Republic of Karakalpakstan',
  ),
  'samarqand': (
    'Samarqand viloyati',
    'Самаркандская область',
    'Samarkand Region',
  ),
  'sirdaryo': ('Sirdaryo viloyati', 'Сырдарьинская область', 'Syrdarya Region'),
  'surxondaryo': (
    'Surxondaryo viloyati',
    'Сурхандарьинская область',
    'Surkhandarya Region',
  ),
  'toshkent_sh': ('Toshkent shahri', 'город Ташкент', 'Tashkent City'),
  'toshkent_v': ('Toshkent viloyati', 'Ташкентская область', 'Tashkent Region'),
  'xorazm': ('Xorazm viloyati', 'Хорезмская область', 'Khorezm Region'),
};

/// Qisqa nomlar ("Andijon", "Андижан", "Andijan").
const _regionShort = <String, (String, String, String)>{
  'andijon': ('Andijon', 'Андижан', 'Andijan'),
  'buxoro': ('Buxoro', 'Бухара', 'Bukhara'),
  'fargona': ("Farg'ona", 'Фергана', 'Fergana'),
  'jizzax': ('Jizzax', 'Джизак', 'Jizzakh'),
  'namangan': ('Namangan', 'Наманган', 'Namangan'),
  'navoiy': ('Navoiy', 'Навои', 'Navoi'),
  'qashqadaryo': ('Qashqadaryo', 'Кашкадарья', 'Kashkadarya'),
  'qoraqalpogiston': ("Qoraqalpog'iston", 'Каракалпакстан', 'Karakalpakstan'),
  'samarqand': ('Samarqand', 'Самарканд', 'Samarkand'),
  'sirdaryo': ('Sirdaryo', 'Сырдарья', 'Syrdarya'),
  'surxondaryo': ('Surxondaryo', 'Сурхандарья', 'Surkhandarya'),
  'toshkent_sh': ('Toshkent sh.', 'г. Ташкент', 'Tashkent City'),
  'toshkent_v': ('Toshkent vil.', 'Ташкентская обл.', 'Tashkent Region'),
  'xorazm': ('Xorazm', 'Хорезм', 'Khorezm'),
};

String _pick((String, String, String) v) => t(v.$1, v.$2, v.$3);

/// Hududning to'liq nomi joriy tilda (topilmasa — ma'lumotdagi nom).
String regionName(String id, String fallback) {
  final v = _regionNames[id];
  return v == null ? fallback : _pick(v);
}

/// Hududning qisqa nomi joriy tilda.
String? regionShortName(String id) {
  final v = _regionShort[id];
  return v == null ? null : _pick(v);
}

/// Model belgilari (ahamiyat grafigi) — `feature` kaliti bo'yicha.
const _featureNames = <String, (String, String, String)>{
  'sti12_l2': (
    'STI-12 (2 oy oldin)',
    'STI-12 (2 месяца назад)',
    'STI-12 (2 months ago)',
  ),
  'sti3': (
    'STI-3 (joriy oy)',
    'STI-3 (текущий месяц)',
    'STI-3 (current month)',
  ),
  'sti12_l1': (
    'STI-12 (1 oy oldin)',
    'STI-12 (1 месяц назад)',
    'STI-12 (1 month ago)',
  ),
  'sti12': (
    'STI-12 (joriy oy)',
    'STI-12 (текущий месяц)',
    'STI-12 (current month)',
  ),
  'precip3': (
    "Yog'in (3 oy yig'indisi)",
    'Осадки (сумма за 3 месяца)',
    'Precipitation (3-month total)',
  ),
  'precip': ("Yog'in", 'Осадки', 'Precipitation'),
  'tm_cos': ('Prognoz oyi (cos)', 'Месяц прогноза (cos)', 'Target month (cos)'),
  'tm_sin': ('Prognoz oyi (sin)', 'Месяц прогноза (sin)', 'Target month (sin)'),
  'lon': ('Uzunlik', 'Долгота', 'Longitude'),
  'lat': ('Kenglik', 'Широта', 'Latitude'),
  'soil_moisture': ('Tuproq namligi', 'Влажность почвы', 'Soil moisture'),
  'humidity': ('Nisbiy namlik', 'Относительная влажность', 'Relative humidity'),
  'wb': ('Suv balansi', 'Водный баланс', 'Water balance'),
  'wind': ('Shamol tezligi', 'Скорость ветра', 'Wind speed'),
  't_anom': (
    'Harorat anomaliyasi',
    'Аномалия температуры',
    'Temperature anomaly',
  ),
};

String featureName(String feature, String fallback) {
  final v = _featureNames[feature];
  return v == null ? fallback : _pick(v);
}
