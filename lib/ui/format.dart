import '../data/models.dart';
import '../i18n/i18n.dart';

const _monthsUz = [
  'Yanvar',
  'Fevral',
  'Mart',
  'Aprel',
  'May',
  'Iyun',
  'Iyul',
  'Avgust',
  'Sentabr',
  'Oktabr',
  'Noyabr',
  'Dekabr',
];
const _monthsRu = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _shortUz = [
  'Yan',
  'Fev',
  'Mar',
  'Apr',
  'May',
  'Iyn',
  'Iyl',
  'Avg',
  'Sen',
  'Okt',
  'Noy',
  'Dek',
];
const _shortRu = [
  'Янв',
  'Фев',
  'Мар',
  'Апр',
  'Май',
  'Июн',
  'Июл',
  'Авг',
  'Сен',
  'Окт',
  'Ноя',
  'Дек',
];
const _shortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Oy nomlari joriy tilda (to'liq).
List<String> get monthNames => switch (lang) {
  Lang.uz => _monthsUz,
  Lang.ru => _monthsRu,
  Lang.en => _monthsEn,
};

/// Oy nomlari joriy tilda (qisqa).
List<String> get monthShort => switch (lang) {
  Lang.uz => _shortUz,
  Lang.ru => _shortRu,
  Lang.en => _shortEn,
};

String monthYear(int year, int month) => '${monthNames[month - 1]} $year';

/// Son formati: o'zbek va rus tilida o'nli kasr vergul bilan, inglizchada nuqta;
/// minus belgisi — haqiqiy minus.
String fmt(double v, [int digits = 2]) {
  final s = v.toStringAsFixed(digits).replaceAll('-', '−');
  return lang == Lang.en ? s : s.replaceAll('.', ',');
}

String fmtSigned(double v, [int digits = 2]) =>
    '${v > 0 ? '+' : ''}${fmt(v, digits)}';

String levelLabel(DeficitLevel l) => switch (l) {
  DeficitLevel.normal => t("Me'yorda", 'В норме', 'Normal'),
  DeficitLevel.moderate => t(
    "O'rtacha tanqislik",
    'Умеренный дефицит',
    'Moderate deficit',
  ),
  DeficitLevel.severe => t(
    'Kuchli tanqislik',
    'Сильный дефицит',
    'Severe deficit',
  ),
};

/// Hudud nomining qisqa shakli ("Andijon viloyati" -> "Andijon").
/// Iloji bo'lsa `Region.shortName` dan foydalaning — u tarjima qilingan.
String shortName(String name) =>
    name.replaceAll(' viloyati', '').replaceAll(' Respublikasi', '');

String dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
