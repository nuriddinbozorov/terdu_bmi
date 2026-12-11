import 'package:flutter/material.dart';

import '../data/models.dart';

const monthNames = [
  'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'Iyun',
  'Iyul', 'Avgust', 'Sentabr', 'Oktabr', 'Noyabr', 'Dekabr',
];

String monthYear(int year, int month) => '${monthNames[month - 1]} $year';

/// Son formati: o'zbek tilida o'nli kasr vergul bilan yoziladi.
String fmt(double v, [int digits = 2]) => v.toStringAsFixed(digits).replaceAll('.', ',');

String fmtSigned(double v, [int digits = 2]) => '${v > 0 ? '+' : ''}${fmt(v, digits)}';

String levelLabel(DeficitLevel l) => switch (l) {
      DeficitLevel.normal => 'Normal',
      DeficitLevel.moderate => "O'rtacha tanqislik",
      DeficitLevel.severe => 'Kuchli tanqislik',
    };

Color levelColor(DeficitLevel l) => switch (l) {
      DeficitLevel.normal => const Color(0xFF2E7D32),
      DeficitLevel.moderate => const Color(0xFFEF6C00),
      DeficitLevel.severe => const Color(0xFFC62828),
    };

IconData levelIcon(DeficitLevel l) => switch (l) {
      DeficitLevel.normal => Icons.check_circle,
      DeficitLevel.moderate => Icons.warning_amber_rounded,
      DeficitLevel.severe => Icons.error,
    };
