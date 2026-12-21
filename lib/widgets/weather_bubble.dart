import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../ui/format.dart';
import 'icons.dart';

/// Telefon: ekranda suzib yuruvchi ob-havo tugmasi. Barmoq bilan istalgan joyga surib
/// qo'yiladi (qo'yib yuborilganda yaqin chetga yopishadi), bosilganda ob-havo ochiladi.
class FloatingWeatherButton extends StatefulWidget {
  const FloatingWeatherButton({super.key, required this.onOpen});

  final VoidCallback onOpen;

  /// Joylashuv sahifalar orasida saqlanadi (0..1 — chap/o'ng, yuqori/past).
  static Offset _saved = const Offset(1, 0.78);

  @override
  State<FloatingWeatherButton> createState() => _FloatingWeatherButtonState();
}

class _FloatingWeatherButtonState extends State<FloatingWeatherButton> {
  static const _w = 104.0, _h = 50.0, _margin = 12.0;

  Offset? _drag; // surilayotgan paytdagi aniq koordinata
  bool _snapping = false;

  Offset _toPixels(Offset rel, Size area) => Offset(
    _margin + rel.dx * (area.width - _w - 2 * _margin),
    _margin + rel.dy * (area.height - _h - 2 * _margin),
  );

  Offset _toRel(Offset px, Size area) => Offset(
    ((px.dx - _margin) / (area.width - _w - 2 * _margin)).clamp(0.0, 1.0),
    ((px.dy - _margin) / (area.height - _h - 2 * _margin)).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final area = c.biggest;
      final pos = _drag ?? _toPixels(FloatingWeatherButton._saved, area);
      return Stack(
        children: [
          AnimatedPositioned(
            duration: _snapping
                ? const Duration(milliseconds: 260)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            onEnd: () => _snapping = false,
            left: pos.dx,
            top: pos.dy,
            child: GestureDetector(
              key: const Key('weather-bubble'),
              onTap: widget.onOpen,
              onPanStart: (_) => setState(() => _drag = pos),
              onPanUpdate: (d) => setState(() {
                final p = (_drag ?? pos) + d.delta;
                _drag = Offset(
                  p.dx.clamp(_margin, area.width - _w - _margin),
                  p.dy.clamp(_margin, area.height - _h - _margin),
                );
              }),
              onPanEnd: (_) => setState(() {
                final rel = _toRel(_drag ?? pos, area);
                // eng yaqin chetga (chap yoki o'ng) yopishadi
                FloatingWeatherButton._saved = Offset(
                  rel.dx < 0.5 ? 0 : 1,
                  rel.dy,
                );
                _drag = null;
                _snapping = true;
              }),
              child: _Bubble(lifted: _drag != null),
            ),
          ),
        ],
      );
    },
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.lifted});

  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final w = st.live?.byRegion['toshkent_sh'];
    return Semantics(
      button: true,
      label: t(
        "Ob-havo bo'limini ochish",
        'Открыть раздел погоды',
        'Open the weather section',
      ),
      child: AnimatedScale(
        scale: lifted ? 1.08 : 1,
        duration: const Duration(milliseconds: 140),
        child: Container(
          width: _FloatingWeatherButtonState._w,
          height: _FloatingWeatherButtonState._h,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B6FA8), Palette.ink],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: Palette.ink.withValues(alpha: lifted ? 0.45 : 0.32),
                blurRadius: lifted ? 26 : 18,
                offset: Offset(0, lifted ? 12 : 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DuoIcon(
                w == null ? Ico.weather : Ico.sky(w.code, day: w.isDay),
                size: 24,
                color: w == null ? Colors.white : Palette.amber,
                tone: 0.5,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w == null ? '—' : '${fmt(w.temp, 0)}°',
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        height: 1.05,
                        fontFeatures: tabular,
                      ),
                    ),
                    Text(
                      t('Ob-havo', 'Погода', 'Weather'),
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ob-havo bo'limini telefonda pastdan chiqadigan katta oynada ko'rsatish.
Future<void> showWeatherSheet(
  BuildContext context, {
  required Widget Function(BuildContext) builder,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: Palette.ink.withValues(alpha: 0.55),
  builder: (ctx) => FractionallySizedBox(
    heightFactor: 0.94,
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: ColoredBox(
        color: Palette.paper,
        child: Column(
          children: [
            // sarlavha: tutqich, nom va yopish tugmasi
            Container(
              color: Palette.ink,
              padding: const EdgeInsets.fromLTRB(18, 6, 6, 4),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      const DuoIcon(Ico.weather, size: 20, color: Palette.sky),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t(
                            'Ob-havo va prognoz',
                            'Погода и прогноз',
                            'Weather and forecast',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('weather-sheet-close'),
                        tooltip: t('Yopish', 'Закрыть', 'Close'),
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: builder(ctx)),
          ],
        ),
      ),
    ),
  ),
);
