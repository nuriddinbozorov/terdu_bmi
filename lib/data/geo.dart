import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

/// Hudud chegaralari (geoBoundaries, © OpenStreetMap contributors, ODbL 1.0).
/// Koordinatalar teng masofali proyeksiyaga o'tkaziladi: x = uzunlik·cos(41°), y = −kenglik.
class UzGeo {
  UzGeo(this.rings, this.bounds, this.source);

  final Map<String, List<List<Offset>>> rings;
  final Rect bounds;
  final String source;

  static const _k = 0.7547; // cos(41°)

  static Future<UzGeo> load() async =>
      parse(await rootBundle.loadString('assets/geo/uz_regions.json'));

  static UzGeo parse(String text) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    final rings = <String, List<List<Offset>>>{};
    (j['regions'] as Map<String, dynamic>).forEach((id, rs) {
      rings[id] = [
        for (final ring in rs as List)
          [
            for (final p in ring as List)
              Offset((p[0] as num).toDouble() * _k, -(p[1] as num).toDouble()),
          ],
      ];
      for (final ring in rings[id]!) {
        for (final o in ring) {
          minX = math.min(minX, o.dx);
          maxX = math.max(maxX, o.dx);
          minY = math.min(minY, o.dy);
          maxY = math.max(maxY, o.dy);
        }
      }
    });
    return UzGeo(
      rings,
      Rect.fromLTRB(minX, minY, maxX, maxY),
      j['source'] as String,
    );
  }

  /// Berilgan o'lchamga sig'diruvchi o'zgartirish (masshtab va siljish).
  (double scale, Offset offset) fit(
    Size size, {
    double padding = 8,
    Rect? focus,
  }) {
    final b = focus ?? bounds;
    final s = math.min(
      (size.width - 2 * padding) / b.width,
      (size.height - 2 * padding) / b.height,
    );
    final off = Offset(
      (size.width - b.width * s) / 2 - b.left * s,
      (size.height - b.height * s) / 2 - b.top * s,
    );
    return (s, off);
  }

  Rect regionBounds(String id) {
    final pts = rings[id]!.expand((r) => r);
    var r = Rect.fromPoints(pts.first, pts.first);
    for (final p in pts) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    return r;
  }

  Path path(String id, double scale, Offset offset) {
    final p = Path()..fillType = PathFillType.evenOdd;
    for (final ring in rings[id]!) {
      p.addPolygon([for (final o in ring) o * scale + offset], true);
    }
    return p;
  }
}
