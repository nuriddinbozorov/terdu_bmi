import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../widgets/brand.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import '../widgets/common.dart';
import '../widgets/sti_chart.dart';
import '../widgets/icons.dart';

Map<String, (String, Color)> get _models => {
  'rf': ('Random Forest', Palette.terracotta),
  'linear': (
    t('Chiziqli regressiya', 'Линейная регрессия', 'Linear regression'),
    Palette.water,
  ),
  'persistence': (
    t(
      "Persistence (o'zgarishsiz)",
      'Persistence (без изменений)',
      'Persistence (no change)',
    ),
    Palette.ink,
  ),
  'climatology': (
    t(
      "Ko'p yillik o'rtacha",
      'Климатология (многолетнее среднее)',
      'Climatology (long-term mean)',
    ),
    Palette.ochre,
  ),
};

class MethodScreen extends StatelessWidget {
  const MethodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.of(context).data;
    final m = data.meta;
    final rs = data.retroSummary;
    final wide = isWide(context);
    final gain = (1 - rs.maeRf / rs.maePersistence) * 100;

    Widget two(Widget a, Widget b) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 20),
              Expanded(child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 20), b],
          );

    return ListView(
      padding: const EdgeInsets.only(top: 28, bottom: 32),
      children: [
        Centered(
          child: PageBanner(
            image: 'assets/images/fields.jpg',
            alignment: const Alignment(0.6, 0),
            icon: Ico.method,
            eyebrow: t('Metodika', 'Методика', 'Methodology'),
            title: t(
              "Ma'lumotdan prognozgacha",
              'От данных к прогнозу',
              'From data to forecast',
            ),
            subtitle: t(
              "Tizim qanday ishlaydi: ochiq ma'lumotlar, suv balansi indeksi, mashinali "
                  "o'qitish modeli va uning tekshiruvi.",
              'Как работает система: открытые данные, индекс водного баланса, модель '
                  'машинного обучения и её проверка.',
              'How the system works: open data, a water balance index, a machine '
                  'learning model and its validation.',
            ),
          ),
        ),
        const SizedBox(height: 20),
        Centered(child: _Pipeline(wide: wide)),
        const SizedBox(height: 20),
        Centered(
          child: two(
            const _Formulas(),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    icon: Ico.database,
                    eyebrow: t("Ma'lumotlar", 'Данные', 'Data'),
                    title: t(
                      'Manbalar va davr',
                      'Источники и период',
                      'Sources and period',
                    ),
                  ),
                  _kv(
                    t('Iqlim', 'Климат', 'Climate'),
                    t(
                      'NASA POWER (MERRA-2 reanalizi), oylik',
                      'NASA POWER (реанализ MERRA-2), помесячно',
                      'NASA POWER (MERRA-2 reanalysis), monthly',
                    ),
                  ),
                  _kv(
                    t('Davr', 'Период', 'Period'),
                    '${m.dataFrom} — ${m.dataTo}',
                  ),
                  _kv(
                    t('Hududlar', 'Регионы', 'Regions'),
                    t(
                      "14: 12 viloyat, Qoraqalpog'iston, Toshkent sh.",
                      '14: 12 областей, Каракалпакстан, г. Ташкент',
                      '14: 12 regions, Karakalpakstan, Tashkent City',
                    ),
                  ),
                  _kv(
                    t("Me'yor davri", 'Базовый период', 'Baseline period'),
                    t(
                      '${m.basePeriod} (WMO tavsiyasi)',
                      '${m.basePeriod} (рекомендация ВМО)',
                      '${m.basePeriod} (WMO recommendation)',
                    ),
                  ),
                  _kv(
                    t("Jonli ma'lumot", 'Оперативные данные', 'Live data'),
                    t(
                      'Open-Meteo: kunlik yog\'in, ET0 (FAO-56)',
                      'Open-Meteo: суточные осадки, ET0 (FAO-56)',
                      'Open-Meteo: daily precipitation, ET0 (FAO-56)',
                    ),
                  ),
                  _kv(
                    t('Xarita', 'Карта', 'Map'),
                    'geoBoundaries, © OpenStreetMap (ODbL)',
                  ),
                  _kv(
                    t('Yangilanish', 'Обновление', 'Updates'),
                    t(
                      'Har oy avtomatik (GitHub Actions)',
                      'Ежемесячно, автоматически (GitHub Actions)',
                      'Monthly, automatic (GitHub Actions)',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  icon: Ico.chart,
                  eyebrow: t(
                    'Modellarni baholash · test davri ${m.testPeriod}',
                    'Оценка моделей · тестовый период ${m.testPeriod}',
                    'Model evaluation · test period ${m.testPeriod}',
                  ),
                  title: t(
                    'Prognoz aniqligi muddatga qarab',
                    'Точность прогноза в зависимости от горизонта',
                    'Forecast accuracy by lead time',
                  ),
                  subtitle: t(
                    "R² — determinatsiya koeffitsiyenti (1 — mukammal prognoz). Modellar test "
                        "davri ma'lumotlarini o'qitishda ko'rmagan; giperparametrlar 1981–2005 / "
                        "2006–2015 bo'linishida tanlangan.",
                    'R² — коэффициент детерминации (1 — идеальный прогноз). Данные тестового '
                        'периода не использовались при обучении; гиперпараметры подобраны на '
                        'разбиении 1981–2005 / 2006–2015.',
                    'R² is the coefficient of determination (1 = perfect forecast). The models '
                        'never saw test-period data during training; hyperparameters were tuned '
                        'on a 1981–2005 / 2006–2015 split.',
                  ),
                ),
                _R2Chart(metrics: data.metrics),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    for (final e in _models.values)
                      LegendItem(color: e.$2, label: e.$1, line: true),
                  ],
                ),
                const SizedBox(height: 16),
                _MetricTable(metrics: data.metrics),
                const SizedBox(height: 14),
                Text(
                  t(
                    "Xulosa: 1–2 oylik muddatda Random Forest va chiziqli regressiya bir xil darajada "
                        "aniq (R² ≈ 0,89 va 0,77) va oddiy taxminlardan ustun. Muddat oshgani sari "
                        "aniqlik kamayadi; 3 oydan uzoq muddatda chiziqli regressiya biroz ustun — bu suv "
                        "tanqisligi jarayoni asosan chiziqli inersiyaga ega ekanini ko'rsatadi.",
                    'Вывод: на горизонте 1–2 месяца Random Forest и линейная регрессия одинаково '
                        'точны (R² ≈ 0,89 и 0,77) и превосходят простые эталонные прогнозы. С ростом '
                        'горизонта точность снижается; на горизонте более 3 месяцев линейная регрессия '
                        'немного точнее — это говорит о том, что дефицит воды развивается в основном '
                        'по линейной инерции.',
                    'Conclusion: at 1–2 month lead times Random Forest and linear regression are '
                        'similarly accurate (R² ≈ 0.89 and 0.77) and outperform the simple baselines. '
                        'Accuracy declines as the lead time grows; beyond 3 months linear regression '
                        'is slightly better, indicating that water scarcity evolves mainly through '
                        'linear persistence.',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: two(
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    icon: Ico.check,
                    eyebrow: t(
                      'Real tekshiruv',
                      'Реальная проверка',
                      'Real-world check',
                    ),
                    title: t(
                      "2026-yil: model ko'rmagan ma'lumotlar",
                      '2026 год: данные, которых модель не видела',
                      '2026: data the model has never seen',
                    ),
                    subtitle: t(
                      "Model 2025-yilgacha o'qitildi va dekabr 2025 holatidan yanvar–iyun "
                          "2026 ni prognoz qildi. So'ng haqiqiy qiymatlar bilan solishtirildi.",
                      'Модель обучена на данных до 2025 года и по состоянию на декабрь 2025 '
                          'спрогнозировала январь–июнь 2026. Затем прогноз сравнили с '
                          'фактическими значениями.',
                      'The model was trained on data up to 2025 and, from the December 2025 '
                          'state, forecast January–June 2026. The forecast was then compared '
                          'with the observed values.',
                    ),
                  ),
                  Wrap(
                    spacing: 28,
                    runSpacing: 20,
                    children: [
                      StatBlock(
                        label: t(
                          'Random Forest xatosi',
                          'Ошибка Random Forest',
                          'Random Forest error',
                        ),
                        value: fmt(rs.maeRf),
                        note: 'MAE',
                        width: 140,
                      ),
                      StatBlock(
                        label: t(
                          'Persistence xatosi',
                          'Ошибка persistence',
                          'Persistence error',
                        ),
                        value: fmt(rs.maePersistence),
                        note: 'MAE',
                        width: 140,
                      ),
                      StatBlock(
                        label: t(
                          'Xato kamaydi',
                          'Снижение ошибки',
                          'Error reduced by',
                        ),
                        value: fmt(gain, 0),
                        unit: '%',
                        color: Palette.water,
                        width: 140,
                      ),
                      StatBlock(
                        label: t(
                          "Oraliqqa tushdi",
                          'Попадание в интервал',
                          'Within interval',
                        ),
                        value: fmt(rs.coverage, 0),
                        unit: '%',
                        note: t(
                          "10–90% prognoz oralig'i",
                          'интервал прогноза 10–90%',
                          '10–90% forecast interval',
                        ),
                        width: 140,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    icon: Ico.model,
                    eyebrow: t(
                      'Model talqini',
                      'Интерпретация модели',
                      'Model interpretation',
                    ),
                    title: t(
                      'Qaysi omillar muhim?',
                      'Какие факторы важны?',
                      'Which factors matter?',
                    ),
                    subtitle: t(
                      "Permutatsiya usuli (3 oylik prognoz): belgi tasodifiy aralashtirilganda "
                          "aniqlik qanchalik pasayadi",
                      'Перестановочный метод (прогноз на 3 месяца): насколько падает точность, '
                          'если значения признака случайно перемешать',
                      'Permutation method (3-month forecast): how much accuracy drops when a '
                          'feature is randomly shuffled',
                    ),
                  ),
                  _ImportanceBars(items: data.importance.take(7).toList()),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  icon: Ico.info,
                  eyebrow: t('Halollik', 'Честно о модели', 'Transparency'),
                  title: t('Cheklovlar', 'Ограничения', 'Limitations'),
                ),
                _Bullet(
                  t(
                    "Har bir hudud uchun uning markazidagi bitta nuqta ma'lumoti olingan; katta "
                        "hududlar ichidagi farqlar hisobga olinmaydi.",
                    'Для каждого региона взяты данные одной точки в его центре; различия внутри '
                        'крупных регионов не учитываются.',
                    'Each region is represented by data from a single point at its centre; '
                        'differences within large regions are not captured.',
                  ),
                ),
                _Bullet(
                  t(
                    "Satellit va reanaliz ma'lumotlari meteostansiyalardan farq qilishi mumkin "
                        "(masalan, Toshkent yog'ini kamroq baholanadi).",
                    'Спутниковые данные и реанализ могут отличаться от данных метеостанций '
                        '(например, осадки в Ташкенте занижены).',
                    'Satellite and reanalysis data may differ from weather-station records '
                        '(for example, Tashkent precipitation is underestimated).',
                  ),
                ),
                _Bullet(
                  t(
                    "Daryo oqimi, suv omborlari va sug'orish uchun suv olish hajmi hisobga "
                        "olinmagan — indeks iqlim omillariga asoslanadi.",
                    'Речной сток, водохранилища и водозабор на орошение не учитываются — '
                        'индекс основан на климатических факторах.',
                    'River flow, reservoirs and irrigation withdrawals are not included — '
                        'the index is based on climatic factors.',
                  ),
                ),
                _Bullet(
                  t(
                    "Tornthveyt formulasi quruq iqlimda bug'lanishni kamroq baholaydi va "
                        "haroratga sezgir.",
                    'Формула Торнтвейта занижает испарение в засушливом климате и '
                        'чувствительна к температуре.',
                    'The Thornthwaite formula underestimates evapotranspiration in arid '
                        'climates and is sensitive to temperature.',
                  ),
                ),
                _Bullet(
                  t(
                    "Ob-havo anomaliyalarini 3 oydan uzoqqa ishonchli bashorat qilib "
                        "bo'lmaydi — shuning uchun 4–6 oylik prognozlar \"taxminiy\" deb belgilangan.",
                    'Погодные аномалии невозможно надёжно предсказать дальше чем на 3 месяца — '
                        'поэтому прогнозы на 4–6 месяцев помечены как «ориентировочные».',
                    'Weather anomalies cannot be reliably predicted more than 3 months ahead — '
                        'so 4–6 month forecasts are marked as "indicative".',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Centered(
          child: Text(
            t(
              "Bitiruv malakaviy ishi: «O'zbekistonda suv tanqisligi muammosini mashinali o'qitish "
                  "orqali tahlil qilish va prognozlash»",
              'Выпускная квалификационная работа: «Анализ и прогнозирование проблемы дефицита '
                  'воды в Узбекистане с помощью машинного обучения»',
              "Bachelor's thesis: \"Analysis and forecasting of water scarcity in Uzbekistan "
                  'using machine learning"',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: serif,
              fontSize: 15,
              color: Palette.muted,
            ),
          ),
        ),
      ],
    );
  }

  static Widget _kv(String k, String v) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Palette.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            k,
            style: const TextStyle(fontSize: 13, color: Palette.muted),
          ),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Pipeline extends StatelessWidget {
  const _Pipeline({required this.wide});

  final bool wide;

  static List<(String, String, String)> get _steps => [
    (
      '01',
      t("Ma'lumot yig'ish", 'Сбор данных', 'Data collection'),
      t(
        "NASA POWER API: 14 hudud, 1981-yildan oylik yog'in, harorat, "
            "namlik, shamol, tuproq namligi",
        'NASA POWER API: 14 регионов, с 1981 года — месячные осадки, температура, '
            'влажность, ветер, влажность почвы',
        'NASA POWER API: 14 regions, monthly precipitation, temperature, humidity, '
            'wind and soil moisture since 1981',
      ),
    ),
    (
      '02',
      t('Suv balansi', 'Водный баланс', 'Water balance'),
      t(
        "Potensial bug'lanish (Tornthveyt) va suv balansi: yog'in − "
            "bug'lanish",
        'Потенциальное испарение (Торнтвейт) и водный баланс: осадки − '
            'испарение',
        'Potential evapotranspiration (Thornthwaite) and water balance: '
            'precipitation − evapotranspiration',
      ),
    ),
    (
      '03',
      t('STI-12 indeksi', 'Индекс STI-12', 'STI-12 index'),
      t(
        "12 oylik yig'ma balansning 1981–2010 me'yoridan standart "
            "chetlanishi",
        'Стандартизованное отклонение 12-месячного накопленного баланса от '
            'нормы 1981–2010',
        'Standardised deviation of the 12-month cumulative balance from the '
            '1981–2010 baseline',
      ),
    ),
    (
      '04',
      'Random Forest',
      t(
        "Har bir muddat (1–6 oy) uchun alohida model; STI-12 o'zgarishi "
            "prognoz qilinadi",
        'Отдельная модель для каждого горизонта (1–6 месяцев); прогнозируется '
            'изменение STI-12',
        'A separate model for each lead time (1–6 months); the change in STI-12 '
            'is forecast',
      ),
    ),
    (
      '05',
      t('Tekshiruv', 'Проверка', 'Validation'),
      t(
        "2016–2025 test davri, 2026 retro-tekshiruv va prognoz oralig'i",
        'Тестовый период 2016–2025, ретропроверка на 2026 год и интервал прогноза',
        '2016–2025 test period, 2026 retro-check and forecast interval',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    Widget step((String, String, String) s, {bool last = false}) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.$1,
            style: const TextStyle(
              fontFamily: serif,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Palette.water,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.$2,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          const SizedBox(height: 4),
          Text(
            s.$3,
            style: const TextStyle(
              fontSize: 12,
              color: Palette.muted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
    if (!wide) {
      return Column(
        children: [
          for (final s in _steps)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: step(s)),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            Expanded(child: step(_steps[i])),
            if (i < _steps.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Center(
                  child: DuoIcon(
                    Ico.arrowRight,
                    size: 16,
                    color: Palette.muted,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Formulas extends StatelessWidget {
  const _Formulas();

  @override
  Widget build(BuildContext context) {
    Widget f(String title, String formula, String note) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Palette.paper,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              formula,
              style: const TextStyle(
                fontFamily: serif,
                fontSize: 16,
                fontStyle: FontStyle.italic,
                color: Palette.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(fontSize: 12, color: Palette.muted),
          ),
        ],
      ),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Ico.formula,
            eyebrow: t('Formulalar', 'Формулы', 'Formulas'),
            title: t(
              'Hisoblash asoslari',
              'Основы расчёта',
              'Calculation basics',
            ),
          ),
          f(
            t(
              "Potensial bug'lanish (Tornthveyt)",
              'Потенциальное испарение (Торнтвейт)',
              'Potential evapotranspiration (Thornthwaite)',
            ),
            'PET = 16 · (L/12) · (N/30) · (10T / I)ᵃ',
            t(
              "T — oylik harorat, I — yillik issiqlik indeksi, L — kun uzunligi, N — oydagi kunlar",
              'T — средняя температура месяца, I — годовой тепловой индекс, L — продолжительность дня, N — число дней в месяце',
              'T — monthly temperature, I — annual heat index, L — day length, N — days in the month',
            ),
          ),
          f(
            t('Suv balansi', 'Водный баланс', 'Water balance'),
            'WB = P − PET',
            t(
              "P — oylik yog'in, mm",
              'P — месячные осадки, мм',
              'P — monthly precipitation, mm',
            ),
          ),
          f(
            t(
              'Suv tanqisligi indeksi',
              'Индекс дефицита воды',
              'Water scarcity index',
            ),
            'STI-12 = (ΣWB₁₂ − μ) / σ',
            t(
              "μ, σ — shu hudud va oy uchun 1981–2010 o'rtachasi va standart chetlanishi",
              'μ, σ — среднее и стандартное отклонение за 1981–2010 для данного региона и месяца',
              'μ, σ — 1981–2010 mean and standard deviation for the given region and month',
            ),
          ),
          f(
            t(
              'Random Forest prognozi',
              'Прогноз Random Forest',
              'Random Forest forecast',
            ),
            'ŷ = STI₁₂(t) + (1/B) · Σ Tᵦ(x)',
            t(
              "B = 300 daraxt; har bir daraxt STI-12 ning h oydagi o'zgarishini bashorat qiladi",
              'B = 300 деревьев; каждое дерево предсказывает изменение STI-12 за h месяцев',
              'B = 300 trees; each tree predicts the change in STI-12 over h months',
            ),
          ),
        ],
      ),
    );
  }
}

class _R2Chart extends StatelessWidget {
  const _R2Chart({required this.metrics});

  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) {
    final bars = [
      for (final e in _models.entries)
        LineChartBarData(
          spots: [
            for (final m in metrics.where((m) => m.model == e.key))
              FlSpot(m.h.toDouble(), m.r2 ?? 0),
          ],
          color: e.value.$2,
          barWidth: e.key == 'rf' ? 3 : 2,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
              radius: 3.5,
              color: Palette.surface,
              strokeColor: e.value.$2,
              strokeWidth: 2,
            ),
          ),
        ),
    ];
    return ChartBox(
      aspectRatio: 2.3,
      maxHeight: 320,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: 6,
          minY: -0.2,
          maxY: 1,
          borderData: FlBorderData(show: false),
          gridData: grid(interval: 0.2),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: 0,
                color: Palette.muted.withValues(alpha: 0.5),
                strokeWidth: 1,
              ),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: leftAxis(
              interval: 0.2,
              reserved: 34,
              f: (v) => fmt(v, 1),
            ),
            bottomTitles: AxisTitles(
              axisNameWidget: Text(
                t(
                  'Prognoz muddati, oy',
                  'Горизонт прогноза, мес.',
                  'Lead time, months',
                ),
                style: const TextStyle(fontSize: 11.5, color: Palette.muted),
              ),
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (v, _) => axisLabel('${v.toInt()}'),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: tooltip(
              (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${_models.values.elementAt(s.barIndex).$1}: ${fmt(s.y)}',
                    const TextStyle(color: Colors.white, fontSize: 12),
                  ),
              ],
            ),
          ),
          lineBarsData: bars,
        ),
      ),
    );
  }
}

class _MetricTable extends StatelessWidget {
  const _MetricTable({required this.metrics});

  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) {
    const hs = [1, 2, 3, 6];
    const head = TextStyle(
      fontSize: 11,
      color: Palette.muted,
      fontWeight: FontWeight.w700,
    );
    Metric? get(String model, int h) =>
        metrics.where((m) => m.model == model && m.h == h).firstOrNull;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 560),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(2)},
          children: [
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(t('MODEL', 'МОДЕЛЬ', 'MODEL'), style: head),
                ),
                for (final h in hs)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      t(
                        '$h OY: R² / MAE',
                        '$h МЕС.: R² / MAE',
                        '$h MO: R² / MAE',
                      ),
                      style: head,
                      textAlign: TextAlign.right,
                    ),
                  ),
              ],
            ),
            for (final e in _models.entries)
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Palette.line)),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      e.value.$1,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: e.value.$2,
                      ),
                    ),
                  ),
                  for (final h in hs)
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(
                        '${fmt(get(e.key, h)?.r2 ?? 0)} / ${fmt(get(e.key, h)?.mae ?? 0)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFeatures: tabular,
                          fontSize: 13,
                          fontWeight: e.key == 'rf'
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ImportanceBars extends StatelessWidget {
  const _ImportanceBars({required this.items});

  final List<Importance> items;

  @override
  Widget build(BuildContext context) {
    final maxV = items.first.value;
    return Column(
      children: [
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 150,
                  child: Text(
                    i.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 12,
                        width: c.maxWidth * (i.value / maxV).clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                          color: Palette.water,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 50,
                  child: Text(
                    fmt(i.value, 3),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 12, fontFeatures: tabular),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 8, right: 10),
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: Palette.ochre,
            shape: BoxShape.circle,
          ),
        ),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
