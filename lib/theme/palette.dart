import 'package:flutter/material.dart';

import '../data/models.dart';

/// "Orol" palitrasi: chuqur dengiz ko'ki, toza suvning firuza rangi, quyosh botishidagi
/// qahrabo va qurg'oqchilikni bildiruvchi olovrang. Fon — sovuq, toza kulrang-ko'k.
abstract final class Palette {
  static const ink = Color(
    0xFF071E2E,
  ); // eng to'q dengiz ko'ki (yon panel, sarlavhalar)
  static const inkSoft = Color(0xFF0F3048);
  static const water = Color(0xFF0B7FA8); // asosiy rang
  static const waterLight = Color(0xFFE1F2F8);
  static const sky = Color(0xFF55C6EE); // yorqin moviy (ikonkadagi suv)
  static const amber = Color(0xFFF3A93C); // urg'u (ikonkadagi to'lqin chizig'i)

  static const paper = Color(0xFFF2F5F8); // sahifa foni
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE3E9EF);
  static const sand = Color(0xFFF1E4CB);

  static const text = Color(0xFF16232D);
  static const muted = Color(0xFF64748B);

  static const ochre = Color(0xFFE39A2D); // o'rtacha tanqislik
  static const terracotta = Color(0xFFD24E2B); // kuchli tanqislik
  static const sage = Color(0xFF169C7F); // me'yor

  static const precip = Color(0xFF1C8FC4);
  static const evap = Color(0xFFF0A548);
  static const forecast = Color(0xFF7A5AF8);

  /// Kartalar soyasi
  static List<BoxShadow> get shadow => [
    BoxShadow(
      color: ink.withValues(alpha: 0.05),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: ink.withValues(alpha: 0.04),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];

  /// Ko'tarilgan (hover, suzuvchi) elementlar soyasi
  static List<BoxShadow> get shadowLg => [
    BoxShadow(
      color: ink.withValues(alpha: 0.12),
      blurRadius: 36,
      offset: const Offset(0, 16),
    ),
    BoxShadow(
      color: ink.withValues(alpha: 0.06),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];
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
      : Color.lerp(
          const Color(0xFFDB9A4A),
          const Color(0xFF8E2F1F),
          (t - 0.5) * 2,
        )!;
}

Color levelColor(DeficitLevel l) => switch (l) {
  DeficitLevel.normal => Palette.sage,
  DeficitLevel.moderate => Palette.ochre,
  DeficitLevel.severe => Palette.terracotta,
};

/// Fon rangiga qarab o'qiladigan matn rangi.
Color onColor(Color bg) =>
    bg.computeLuminance() > 0.45 ? Palette.text : Colors.white;
