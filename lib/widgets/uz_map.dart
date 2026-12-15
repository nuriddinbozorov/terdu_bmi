import 'package:flutter/material.dart';

import '../data/geo.dart';
import '../theme/palette.dart';

/// O'zbekiston hududlari xaritasi (xoroplet). Chegaralar: geoBoundaries / OpenStreetMap.
class UzMap extends StatefulWidget {
  const UzMap({
    super.key,
    required this.geo,
    required this.colorOf,
    this.selected,
    this.onTap,
    this.tooltipOf,
    this.focus,
    this.borderColor = Palette.surface,
    this.padding = 8,
  });

  final UzGeo geo;
  final Color Function(String id) colorOf;
  final String? selected;
  final ValueChanged<String>? onTap;

  /// Sichqoncha ustiga kelganda ko'rsatiladigan matn (null — ko'rsatilmaydi).
  final String? Function(String id)? tooltipOf;

  /// Faqat shu hududga yaqinlashtirish (mini xarita uchun).
  final String? focus;
  final Color borderColor;
  final double padding;

  @override
  State<UzMap> createState() => _UzMapState();
}

class _UzMapState extends State<UzMap> {
  String? _hover;
  Offset _pointer = Offset.zero;
  Size? _size;
  Map<String, Path> _paths = {};

  void _build(Size size) {
    if (_size == size && _paths.isNotEmpty) return;
    _size = size;
    final g = widget.geo;
    final focus = widget.focus == null
        ? null
        : g.regionBounds(widget.focus!).inflate(0.15);
    final (s, off) = g.fit(size, padding: widget.padding, focus: focus);
    _paths = {for (final id in g.rings.keys) id: g.path(id, s, off)};
  }

  String? _hit(Offset p) {
    // Toshkent shahri Toshkent viloyati ichida — avval kichik hududlar tekshiriladi
    final ids = _paths.keys.toList()
      ..sort(
        (a, b) => _paths[a]!.getBounds().width.compareTo(
          _paths[b]!.getBounds().width,
        ),
      );
    for (final id in ids) {
      if (_paths[id]!.contains(p)) return id;
    }
    return null;
  }

  @override
  void didUpdateWidget(UzMap old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) _paths = {};
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      _build(size);
      final tip = _hover == null ? null : widget.tooltipOf?.call(_hover!);
      final interactive = widget.onTap != null || widget.tooltipOf != null;
      Widget map = ClipRect(
        child: CustomPaint(
          size: size,
          painter: _MapPainter(
            paths: _paths,
            colorOf: widget.colorOf,
            selected: widget.selected,
            hover: _hover,
            border: widget.borderColor,
          ),
        ),
      );
      if (interactive) {
        map = MouseRegion(
          cursor: _hover != null && widget.onTap != null
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          onHover: (e) => setState(() {
            _pointer = e.localPosition;
            _hover = _hit(e.localPosition);
          }),
          onExit: (_) => setState(() => _hover = null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (e) {
              final id = _hit(e.localPosition);
              if (id != null) widget.onTap?.call(id);
            },
            child: map,
          ),
        );
      }
      return Stack(
        clipBehavior: Clip.none,
        children: [
          map,
          if (tip != null)
            Positioned(
              left: (_pointer.dx + 14).clamp(0, size.width - 200),
              top: (_pointer.dy - 10).clamp(0, size.height - 60),
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.ink,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 8),
                    ],
                  ),
                  child: Text(
                    tip,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.paths,
    required this.colorOf,
    required this.selected,
    required this.hover,
    required this.border,
  });

  final Map<String, Path> paths;
  final Color Function(String) colorOf;
  final String? selected, hover;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    // Toshkent shahri oxirida chiziladi (viloyat ustida ko'rinishi uchun)
    final order = paths.keys.toList()
      ..sort(
        (a, b) =>
            paths[b]!.getBounds().width.compareTo(paths[a]!.getBounds().width),
      );
    for (final id in order) {
      canvas.drawPath(paths[id]!, Paint()..color = colorOf(id));
      canvas.drawPath(
        paths[id]!,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final id in [hover, selected]) {
      if (id == null || !paths.containsKey(id)) continue;
      canvas.drawPath(
        paths[id]!,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = id == selected ? 2.4 : 1.6
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
