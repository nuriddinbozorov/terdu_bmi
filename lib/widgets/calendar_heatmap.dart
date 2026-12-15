import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/palette.dart';
import '../ui/format.dart';

/// Qurg'oqchilik kalendari: ustunlar — yillar, qatorlar — oylar, rang — STI-12.
class CalendarHeatmap extends StatelessWidget {
  const CalendarHeatmap({super.key, required this.history});

  final List<MonthValue> history;

  @override
  Widget build(BuildContext context) {
    final byKey = {for (final m in history) m.year * 12 + m.month - 1: m.sti};
    final y0 = history.first.year, y1 = history.last.year;
    final years = [for (var y = y0; y <= y1; y++) y];
    const cell = 13.0, gap = 1.5, labelW = 30.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var m = 1; m <= 12; m++)
            Row(
              children: [
                SizedBox(
                  width: labelW,
                  child: Text(
                    monthShort[m - 1],
                    style: const TextStyle(fontSize: 10, color: Palette.muted),
                  ),
                ),
                for (final y in years)
                  Builder(
                    builder: (context) {
                      final v = byKey[y * 12 + m - 1];
                      final box = Container(
                        width: cell,
                        height: cell,
                        margin: const EdgeInsets.all(gap / 2),
                        decoration: BoxDecoration(
                          color: v == null
                              ? Palette.line.withValues(alpha: 0.4)
                              : stiColor(v),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                      return v == null
                          ? box
                          : Tooltip(
                              message: '${monthYear(y, m)}\nSTI-12: ${fmt(v)}',
                              waitDuration: const Duration(milliseconds: 150),
                              child: box,
                            );
                    },
                  ),
              ],
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              const SizedBox(width: labelW),
              for (final y in years)
                SizedBox(
                  width: cell + gap,
                  child: y % 5 == 0
                      ? Text(
                          '$y',
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Palette.muted,
                          ),
                        )
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
