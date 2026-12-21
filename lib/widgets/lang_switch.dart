import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../theme/palette.dart';

/// Davlat bayrog'i (vektor ko'rinishda chiziladi — Windows'da emoji-bayroqlar
/// ko'rinmaydi, shuning uchun rasm sifatida chizamiz).
class LangFlag extends StatelessWidget {
  const LangFlag(this.lang, {super.key, this.width = 22});

  final Lang lang;
  final double width;

  @override
  Widget build(BuildContext context) {
    final h = width * 2 / 3;
    return Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(h * 0.22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(h * 0.22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 0.6,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(h * 0.22),
        child: CustomPaint(painter: _FlagPainter(lang)),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  _FlagPainter(this.lang);

  final Lang lang;

  @override
  void paint(Canvas canvas, Size s) {
    switch (lang) {
      case Lang.uz:
        _uz(canvas, s);
      case Lang.ru:
        _ru(canvas, s);
      case Lang.en:
        _gb(canvas, s);
    }
  }

  void _bands(Canvas c, Size s, List<(double, Color)> bands) {
    var y = 0.0;
    for (final (part, color) in bands) {
      final h = s.height * part;
      c.drawRect(Rect.fromLTWH(0, y, s.width, h), Paint()..color = color);
      y += h;
    }
  }

  // O'zbekiston: ko'k, oq, yashil va ingichka qizil chiziqlar; yarim oy va yulduzlar.
  void _uz(Canvas c, Size s) {
    const blue = Color(0xFF0099B5);
    _bands(c, s, const [
      (0.32, blue),
      (0.02, Color(0xFFCE1126)),
      (0.32, Colors.white),
      (0.02, Color(0xFFCE1126)),
      (0.32, Color(0xFF1EB53A)),
    ]);
    final cy = s.height * 0.16;
    final r = s.height * 0.115;
    final cx = s.width * 0.15;
    c.saveLayer(Rect.fromLTWH(0, 0, s.width, s.height * 0.32), Paint());
    c.drawCircle(Offset(cx, cy), r, Paint()..color = Colors.white);
    c.drawCircle(
      Offset(cx + r * 0.38, cy),
      r * 0.86,
      Paint()..blendMode = BlendMode.clear,
    );
    c.restore();
    // 12 yulduz o'rniga uch qator mayda nuqtalar
    final dot = Paint()..color = Colors.white;
    final dr = math.max(0.45, s.height * 0.022);
    for (var row = 0; row < 3; row++) {
      for (var k = row == 0 ? 2 : (row == 1 ? 1 : 0); k < 5; k++) {
        c.drawCircle(
          Offset(
            cx + r * 1.2 + k * s.width * 0.045,
            cy - r * 0.7 + row * r * 0.7,
          ),
          dr,
          dot,
        );
      }
    }
  }

  // Rossiya: oq, ko'k, qizil.
  void _ru(Canvas c, Size s) => _bands(c, s, const [
    (1 / 3, Colors.white),
    (1 / 3, Color(0xFF0039A6)),
    (1 / 3, Color(0xFFD52B1E)),
  ]);

  // Buyuk Britaniya (ingliz tili).
  void _gb(Canvas c, Size s) {
    const navy = Color(0xFF012169);
    const red = Color(0xFFC8102E);
    c.drawRect(Offset.zero & s, Paint()..color = navy);
    final w = s.width, h = s.height;
    final diag = Paint()
      ..color = Colors.white
      ..strokeWidth = h * 0.2;
    c.drawLine(Offset.zero, Offset(w, h), diag);
    c.drawLine(Offset(w, 0), Offset(0, h), diag);
    final diagRed = Paint()
      ..color = red
      ..strokeWidth = h * 0.07;
    c.drawLine(Offset.zero, Offset(w, h), diagRed);
    c.drawLine(Offset(w, 0), Offset(0, h), diagRed);
    final white = Paint()..color = Colors.white;
    c.drawRect(
      Rect.fromCenter(center: Offset(w / 2, h / 2), width: w, height: h * 0.34),
      white,
    );
    c.drawRect(
      Rect.fromCenter(center: Offset(w / 2, h / 2), width: h * 0.34, height: h),
      white,
    );
    final r = Paint()..color = red;
    c.drawRect(
      Rect.fromCenter(center: Offset(w / 2, h / 2), width: w, height: h * 0.2),
      r,
    );
    c.drawRect(
      Rect.fromCenter(center: Offset(w / 2, h / 2), width: h * 0.2, height: h),
      r,
    );
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.lang != lang;
}

/// Kompyuter: yon paneldagi segmentli tanlagich — faol til ostida
/// siljib yuruvchi yorqin "tabletka", har bir tilda bayroq va kod.
class LangSegmented extends StatelessWidget {
  const LangSegmented({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Lang>(
    valueListenable: langNotifier,
    builder: (context, current, _) => Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / Lang.values.length;
          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                left: w * current.index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0.09),
                      ],
                    ),
                    border: Border.all(
                      color: Palette.sky.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
              Row(
                // Har bir tugma to'liq balandlikda — bayroq va kod o'rtada turadi
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final l in Lang.values)
                    Expanded(
                      child: Tooltip(
                        message: l.native,
                        waitDuration: const Duration(milliseconds: 500),
                        child: InkWell(
                          key: Key('lang-${l.name}'),
                          borderRadius: BorderRadius.circular(9),
                          onTap: () => setLang(l),
                          child: Semantics(
                            button: true,
                            selected: l == current,
                            label: l.native,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedOpacity(
                                  duration: const Duration(milliseconds: 200),
                                  opacity: l == current ? 1 : 0.55,
                                  child: LangFlag(l, width: 18),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l.code,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: l == current
                                        ? Colors.white
                                        : Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Telefon: bitta ixcham tugma (joriy bayroq + kod). Bosilganda tillar
/// ro'yxati ochiladi — uchta tugma yonma-yon turib panelni to'ldirmaydi.
class LangMenuButton extends StatelessWidget {
  const LangMenuButton({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Lang>(
    valueListenable: langNotifier,
    builder: (context, current, _) => Theme(
      // Tanlangan til qatori — sayt uslubidagi yumshoq moviy fon
      data: Theme.of(context).copyWith(
        highlightColor: Palette.sky.withValues(alpha: 0.14),
        hoverColor: Colors.white.withValues(alpha: 0.06),
        splashColor: Palette.sky.withValues(alpha: 0.12),
      ),
      // Bosilganda va sichqoncha ustida paydo bo'ladigan fon tugmaning
      // yumaloq burchaklari bo'yicha kesiladi
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: PopupMenuButton<Lang>(
          key: const Key('lang-menu'),
          tooltip: t('Tilni tanlash', 'Выбрать язык', 'Choose language'),
          initialValue: current,
          onSelected: setLang,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 8),
          color: Palette.inkSoft,
          elevation: 12,
          shadowColor: Colors.black,
          constraints: const BoxConstraints(minWidth: 200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
          itemBuilder: (context) => [
            for (final l in Lang.values)
              PopupMenuItem<Lang>(
                key: Key('lang-item-${l.name}'),
                value: l,
                height: 48,
                child: Row(
                  children: [
                    LangFlag(l, width: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l.native,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: l == current
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (l == current)
                      const Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: Palette.sky,
                      )
                    else
                      Text(
                        l.code,
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 34,
            padding: const EdgeInsets.only(left: 8, right: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LangFlag(current, width: 20),
                const SizedBox(width: 7),
                Text(
                  current.code,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Colors.white60,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
