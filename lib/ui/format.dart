import '../data/models.dart';

const monthNames = [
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

const monthShort = [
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

String monthYear(int year, int month) => '${monthNames[month - 1]} $year';

/// Son formati: o'zbek tilida o'nli kasr vergul bilan, minus belgisi — haqiqiy minus.
String fmt(double v, [int digits = 2]) =>
    v.toStringAsFixed(digits).replaceAll('.', ',').replaceAll('-', '−');

String fmtSigned(double v, [int digits = 2]) =>
    '${v > 0 ? '+' : ''}${fmt(v, digits)}';

String levelLabel(DeficitLevel l) => switch (l) {
  DeficitLevel.normal => 'Me\'yorda',
  DeficitLevel.moderate => "O'rtacha tanqislik",
  DeficitLevel.severe => 'Kuchli tanqislik',
};

/// Hudud nomining qisqa shakli ("Andijon viloyati" -> "Andijon").
String shortName(String name) =>
    name.replaceAll(' viloyati', '').replaceAll(' Respublikasi', '');

String dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
