import 'package:flutter/material.dart';

import '../data/models.dart';

/// "Suv va cho'l" palitrasi: Orol dengizining chuqur ko'ki, daryo suvi, cho'l qumi va
/// qurg'oqchilikni bildiruvchi terrakota.
abstract final class Palette {
  static const ink = Color(0xFF0B2A3C); // chuqur Orol ko'ki
  static const inkSoft = Color(0xFF16405A);
  static const water = Color(0xFF0E6E8C); // asosiy rang
  static const waterLight = Color(0xFFD5EAF0);
  static const sky = Color(0xFF7FB8CC);

  static const paper = Color(0xFFF5F0E6); // fon: issiq qog'oz rangi
  static const surface = Color(0xFFFFFDF8);
  static const line = Color(0xFFE4DACA);
  static const sand = Color(0xFFE9D9B8);

  static const text = Color(0xFF1C2B33);
  static const muted = Color(0xFF5F6C71);

  static const ochre = Color(0xFFC98A2E); // o'rtacha tanqislik
  static const terracotta = Color(0xFFAE3F27); // kuchli tanqislik
  static const sage = Color(0xFF3F8C7C); // normal

  static const precip = Color(0xFF2F7FA6);
  static const evap = Color(0xFFD29B4C);
  static const forecast = Color(0xFF6B4C9A);
}

/// STI-12 uchun ikki tomonlama rang shkalasi: nam (ko'k) — me'yor (och) — quruq (terrakota).
Color stiColor(double sti) {
  const stops = <(double, Color)>[
    (-2.5, Color(0xFF7E2A1B)),
    (-1.5, Color(0xFFB8492B)),
    (-1.0, Color(0xFFD98C3F)),
    (-0.5, Color(0xFFEBC889)),
    (0.0, Color(0xFFEDE6D3)),
    (0.5, Color(0xFFB7D8D8)),
    (1.0, Color(0xFF79B4C4)),
    (2.0, Color(0xFF2F7FA6)),
    (3.0, Color(0xFF0E4E6E)),
  ];
  if (sti <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    if (sti <= stops[i].$1) {
      final (a, ca) = stops[i - 1];
      final (b, cb) = stops[i];
      return Color.lerp(ca, cb, (sti - a) / (b - a))!;
    }
  }
  return stops.last.$2;
}

/// 0–100 % uchun ketma-ket shkala (ssenariylar xaritasi): qum — to'q sariq — terrakota.
Color shareColor(double pct) {
  final t = (pct / 100).clamp(0.0, 1.0);
  return t < 0.5
      ? Color.lerp(const Color(0xFFF1E8D2), const Color(0xFFDB9A4A), t * 2)!
      : Color.lerp(const Color(0xFFDB9A4A), const Color(0xFF8E2F1F), (t - 0.5) * 2)!;
}

Color levelColor(DeficitLevel l) => switch (l) {
      DeficitLevel.normal => Palette.sage,
      DeficitLevel.moderate => Palette.ochre,
      DeficitLevel.severe => Palette.terracotta,
    };

/// Fon rangiga qarab o'qiladigan matn rangi.
Color onColor(Color bg) =>
    bg.computeLuminance() > 0.45 ? Palette.text : Colors.white;
