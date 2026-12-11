import 'package:flutter/material.dart';

import 'palette.dart';

const sans = 'Manrope';
const serif = 'Fraunces';

/// Raqamlar ustunlarda tekis turishi uchun (jadval raqamlari).
const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.water,
    primary: Palette.water,
    onPrimary: Colors.white,
    secondary: Palette.ochre,
    surface: Palette.surface,
    onSurface: Palette.text,
    outline: Palette.line,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: sans);
  final t = base.textTheme;
  TextStyle? display(TextStyle? s, double size, {FontWeight w = FontWeight.w600}) =>
      s?.copyWith(fontFamily: serif, fontSize: size, fontWeight: w, height: 1.15,
          letterSpacing: -0.4, color: Palette.ink);

  return base.copyWith(
    scaffoldBackgroundColor: Palette.paper,
    textTheme: t.copyWith(
      displayLarge: display(t.displayLarge, 52),
      displayMedium: display(t.displayMedium, 40),
      displaySmall: display(t.displaySmall, 32),
      headlineMedium: display(t.headlineMedium, 26),
      headlineSmall: display(t.headlineSmall, 22),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Palette.ink),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: Palette.ink),
      bodyLarge: t.bodyLarge?.copyWith(color: Palette.text, height: 1.5),
      bodyMedium: t.bodyMedium?.copyWith(color: Palette.text, height: 1.5),
      bodySmall: t.bodySmall?.copyWith(color: Palette.muted, height: 1.45),
      labelSmall: t.labelSmall?.copyWith(
          color: Palette.muted, letterSpacing: 1.1, fontWeight: FontWeight.w700),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1, space: 1),
    sliderTheme: base.sliderTheme.copyWith(
      activeTrackColor: Palette.water,
      inactiveTrackColor: Palette.line,
      thumbColor: Palette.ink,
      overlayColor: Palette.water.withValues(alpha: 0.12),
      valueIndicatorColor: Palette.ink,
      trackHeight: 4,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        side: const WidgetStatePropertyAll(BorderSide(color: Palette.line)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Palette.ink : Palette.surface),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : Palette.text),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: sans, fontWeight: FontWeight.w600, fontSize: 13)),
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
          color: Palette.ink, borderRadius: BorderRadius.all(Radius.circular(6))),
      textStyle: TextStyle(color: Colors.white, fontSize: 12, fontFamily: sans),
    ),
  );
}
