import 'package:flutter/material.dart';
import 'package:solar_icons/solar_icons.dart';

import '../data/live_weather.dart';
import '../theme/palette.dart';

/// Ikki qatlamli ("duotone") ikonka: to'ldirilgan shakl och fon sifatida, ustida chiziqli
/// kontur. Solar Icons to'plamining Bold va Outline uslublari bir xil geometriyada.
class Duo {
  const Duo(this.fill, this.line);

  /// Faqat kontur (masalan, belgilanmagan katakcha).
  const Duo.line(this.line) : fill = null;

  final IconData? fill;
  final IconData line;
}

/// Ilovadagi barcha ikonkalar bir joyda — ma'no bo'yicha nomlangan.
abstract final class Ico {
  // bo'limlar
  static const monitoring = Duo(SolarIconsBold.map, SolarIconsOutline.map);
  static const regions = Duo(
    SolarIconsBold.mapPointWave,
    SolarIconsOutline.mapPointWave,
  );
  static const weather = Duo(
    SolarIconsBold.cloudSun2,
    SolarIconsOutline.cloudSun2,
  );
  static const scenarios = Duo(
    SolarIconsBold.tuning_2,
    SolarIconsOutline.tuning_2,
  );
  static const method = Duo(
    SolarIconsBold.testTube,
    SolarIconsOutline.testTube,
  );
  static const ai = Duo(SolarIconsBold.stars, SolarIconsOutline.stars);

  // umumiy
  static const chart = Duo(
    SolarIconsBold.graphNewUp,
    SolarIconsOutline.graphNewUp,
  );
  static const trendUp = Duo(SolarIconsBold.graphUp, SolarIconsOutline.graphUp);
  static const trendDown = Duo(
    SolarIconsBold.graphDown,
    SolarIconsOutline.graphDown,
  );
  static const refresh = Duo(
    SolarIconsBold.refreshCircle,
    SolarIconsOutline.refreshCircle,
  );
  static const check = Duo(
    SolarIconsBold.checkCircle,
    SolarIconsOutline.checkCircle,
  );
  static const checked = Duo(
    SolarIconsBold.checkSquare,
    SolarIconsOutline.checkSquare,
  );
  static const unchecked = Duo.line(SolarIconsOutline.stop);
  static const warning = Duo(
    SolarIconsBold.dangerTriangle,
    SolarIconsOutline.dangerTriangle,
  );
  static const shield = Duo(
    SolarIconsBold.shieldWarning,
    SolarIconsOutline.shieldWarning,
  );
  static const send = Duo(SolarIconsBold.plain, SolarIconsOutline.plain);
  static const play = Duo(
    SolarIconsBold.playCircle,
    SolarIconsOutline.playCircle,
  );
  static const pause = Duo(
    SolarIconsBold.pauseCircle,
    SolarIconsOutline.pauseCircle,
  );
  static const info = Duo(
    SolarIconsBold.infoCircle,
    SolarIconsOutline.infoCircle,
  );
  static const passport = Duo(
    SolarIconsBold.passport,
    SolarIconsOutline.passport,
  );
  static const matrix = Duo(
    SolarIconsBold.widget_4,
    SolarIconsOutline.widget_4,
  );
  static const drop = Duo(
    SolarIconsBold.waterdrop,
    SolarIconsOutline.waterdrop,
  );
  static const database = Duo(
    SolarIconsBold.database,
    SolarIconsOutline.database,
  );
  static const offline = Duo(
    SolarIconsBold.cloudCross,
    SolarIconsOutline.cloudCross,
  );
  static const calendar = Duo(
    SolarIconsBold.calendar,
    SolarIconsOutline.calendar,
  );
  static const model = Duo(SolarIconsBold.cpuBolt, SolarIconsOutline.cpuBolt);
  static const formula = Duo(
    SolarIconsBold.calculator,
    SolarIconsOutline.calculator,
  );
  static const arrowRight = Duo(
    SolarIconsBold.arrowRight,
    SolarIconsOutline.arrowRight,
  );
  static const arrowLeft = Duo(
    SolarIconsBold.arrowLeft,
    SolarIconsOutline.arrowLeft,
  );
  static const sort = Duo(
    SolarIconsBold.sortFromTopToBottom,
    SolarIconsOutline.sortFromTopToBottom,
  );
  static const chat = Duo(
    SolarIconsBold.chatRoundDots,
    SolarIconsOutline.chatRoundDots,
  );
  static const question = Duo(
    SolarIconsBold.questionCircle,
    SolarIconsOutline.questionCircle,
  );
  static const lightbulb = Duo(
    SolarIconsBold.lightbulbMinimalistic,
    SolarIconsOutline.lightbulbMinimalistic,
  );

  // ob-havo
  static const sun = Duo(SolarIconsBold.sun, SolarIconsOutline.sun);
  static const moon = Duo(
    SolarIconsBold.moonStars,
    SolarIconsOutline.moonStars,
  );
  static const cloudSun = Duo(
    SolarIconsBold.cloudSun2,
    SolarIconsOutline.cloudSun2,
  );
  static const cloudMoon = Duo(
    SolarIconsBold.cloudyMoon,
    SolarIconsOutline.cloudyMoon,
  );
  static const clouds = Duo(SolarIconsBold.clouds, SolarIconsOutline.clouds);
  static const fog = Duo(SolarIconsBold.fog, SolarIconsOutline.fog);
  static const drizzle = Duo(
    SolarIconsBold.cloudWaterdrop,
    SolarIconsOutline.cloudWaterdrop,
  );
  static const rain = Duo(
    SolarIconsBold.cloudRain,
    SolarIconsOutline.cloudRain,
  );
  static const snow = Duo(
    SolarIconsBold.cloudSnowfall,
    SolarIconsOutline.cloudSnowfall,
  );
  static const storm = Duo(
    SolarIconsBold.cloudStorm,
    SolarIconsOutline.cloudStorm,
  );
  static const wind = Duo(SolarIconsBold.wind, SolarIconsOutline.wind);
  static const humidity = Duo(
    SolarIconsBold.waterdrops,
    SolarIconsOutline.waterdrops,
  );
  static const thermometer = Duo(
    SolarIconsBold.thermometer,
    SolarIconsOutline.thermometer,
  );
  static const sunrise = Duo(SolarIconsBold.sunrise, SolarIconsOutline.sunrise);
  static const sunset = Duo(SolarIconsBold.sunset, SolarIconsOutline.sunset);
  static const umbrella = Duo(
    SolarIconsBold.umbrella,
    SolarIconsOutline.umbrella,
  );
  static const uv = Duo(SolarIconsBold.sun2, SolarIconsOutline.sun2);
  static const pressure = Duo(
    SolarIconsBold.speedometerMiddle,
    SolarIconsOutline.speedometerMiddle,
  );
  static const soil = Duo(SolarIconsBold.leaf, SolarIconsOutline.leaf);
  static const evaporation = Duo(
    SolarIconsBold.waterSun,
    SolarIconsOutline.waterSun,
  );
  static const location = Duo(
    SolarIconsBold.mapPoint,
    SolarIconsOutline.mapPoint,
  );
  static const chevronDown = Duo.line(SolarIconsOutline.altArrowDown);

  static Duo sky(int code, {bool day = true}) => switch (skyOf(code)) {
    Sky.clear => day ? sun : moon,
    Sky.partly => day ? cloudSun : cloudMoon,
    Sky.cloudy => clouds,
    Sky.fog => fog,
    Sky.drizzle => drizzle,
    Sky.rain => rain,
    Sky.snow => snow,
    Sky.storm => storm,
  };
}

/// Duotone ikonka: [Duo.fill] — [tone] shaffofligida, [Duo.line] — to'liq rangda.
class DuoIcon extends StatelessWidget {
  const DuoIcon(this.icon, {super.key, this.size, this.color, this.tone = 0.3});

  final Duo icon;
  final double? size;
  final Color? color;
  final double tone;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final c = color ?? theme.color ?? Palette.ink;
    final s = size ?? theme.size ?? 24;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (icon.fill != null)
            Icon(
              icon.fill,
              size: s,
              color: c.withValues(alpha: c.a * tone),
            ),
          Icon(icon.line, size: s, color: c),
        ],
      ),
    );
  }
}

/// Premium ikonka plitkasi: gradientli yumaloq kvadrat, ichki yorug'lik va rangli soya.
/// [soft] — och fonli varianti (ro'yxatlar va kichik kartalar uchun).
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.size = 42,
    this.color = Palette.water,
    this.soft = false,
  });

  final Duo icon;
  final double size;
  final Color color;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size * 0.32);
    if (soft) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.16),
              color.withValues(alpha: 0.06),
            ],
          ),
          border: Border.all(color: color.withValues(alpha: 0.14)),
        ),
        child: Center(
          child: DuoIcon(icon, size: size * 0.54, color: color, tone: 0.35),
        ),
      );
    }
    final hsl = HSLColor.fromColor(color);
    final light = hsl
        .withLightness((hsl.lightness + 0.14).clamp(0.0, 0.92))
        .toColor();
    final deep = hsl
        .withLightness((hsl.lightness - 0.08).clamp(0.05, 1.0))
        .toColor();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, deep],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.32),
            blurRadius: size * 0.36,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: 0.18),
            Colors.white.withValues(alpha: 0),
          ],
        ),
      ),
      child: Center(
        child: DuoIcon(icon, size: size * 0.54, color: Colors.white, tone: 0.4),
      ),
    );
  }
}
