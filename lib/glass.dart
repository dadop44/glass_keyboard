import 'package:flutter/material.dart';

Color _w(int a) => Color.fromARGB(a, 255, 255, 255);

enum GlassKind { normal, special, accent, active, pressed }

/// Colours for the glass look. Two variants: dark glass (white text) and
/// light glass (dark text).
class GlassPalette {
  const GlassPalette({
    required this.dark,
    required this.text,
    required this.sub,
    required this.panelTint,
    required this.panel,
    required this.key,
    required this.special,
    required this.accent,
    required this.active,
    required this.pressed,
    required this.rimTop,
    required this.rimBottom,
    required this.highlight,
    required this.shadow,
    required this.popup,
  });

  final bool dark;
  final Color text;
  final Color sub;
  final Color panelTint;
  final List<Color> panel;
  final List<Color> key;
  final List<Color> special;
  final List<Color> accent;
  final List<Color> active;
  final List<Color> pressed;
  final Color rimTop;
  final Color rimBottom;
  final Color highlight;
  final Color shadow;
  final Color popup;

  static const GlassPalette darkGlass = GlassPalette(
    dark: true,
    text: Color(0xFFFFFFFF),
    sub: Color(0x99FFFFFF),
    panelTint: Color(0x4E0E162E),
    panel: [Color(0x46FFFFFF), Color(0x10FFFFFF)],
    key: [Color(0x60FFFFFF), Color(0x22FFFFFF)],
    special: [Color(0x40AFD2FF), Color(0x18829EFF)],
    accent: [Color(0xC86EB4FF), Color(0x82466EFF)],
    active: [Color(0x96FFFFFF), Color(0x46FFFFFF)],
    pressed: [Color(0xAAFFFFFF), Color(0x50FFFFFF)],
    rimTop: Color(0xDCFFFFFF),
    rimBottom: Color(0x24FFFFFF),
    highlight: Color(0x78FFFFFF),
    shadow: Color(0x2E000000),
    popup: Color(0xE61B2440),
  );

  static const GlassPalette lightGlass = GlassPalette(
    dark: false,
    text: Color(0xFF14213D),
    sub: Color(0x9914213D),
    panelTint: Color(0x6EECF2FF),
    panel: [Color(0x96FFFFFF), Color(0x46FFFFFF)],
    key: [Color(0xC8FFFFFF), Color(0x78FFFFFF)],
    special: [Color(0x96D6E2F6), Color(0x64BECEEC)],
    accent: [Color(0xE64A8CFF), Color(0xC82864EB)],
    active: [Color(0xFFFFFFFF), Color(0xD2FFFFFF)],
    pressed: [Color(0xEBFFFFFF), Color(0xAAFFFFFF)],
    rimTop: Color(0xFFFFFFFF),
    rimBottom: Color(0x6EFFFFFF),
    highlight: Color(0xA0FFFFFF),
    shadow: Color(0x24324A5A),
    popup: Color(0xF2FFFFFF),
  );
}

/// One liquid-glass tile: soft outside shadow, translucent gradient body,
/// specular highlight on the upper half and a light-catching rim.
class GlassPainter extends CustomPainter {
  const GlassPainter({
    required this.kind,
    this.pal = GlassPalette.darkGlass,
    this.pressed = false,
    this.radius = 11,
  });

  final GlassKind kind;
  final GlassPalette pal;
  final bool pressed;
  final double radius;

  List<Color> get _fill {
    if (pressed || kind == GlassKind.pressed) return pal.pressed;
    switch (kind) {
      case GlassKind.special:
        return pal.special;
      case GlassKind.accent:
        return pal.accent;
      case GlassKind.active:
        return pal.active;
      default:
        return pal.key;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // Shadow only outside the tile so the glass itself stays clear.
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(24))
      ..addRRect(rr));
    canvas.drawRRect(
      rr.shift(const Offset(0, 1.5)),
      Paint()
        ..color = pal.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.restore();

    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _fill,
        ).createShader(rect),
    );

    final hl = RRect.fromLTRBR(
        2.5, 1.5, size.width - 2.5, size.height * 0.55, Radius.circular(radius - 2));
    canvas.drawRRect(
      hl,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.highlight, _w(0)],
        ).createShader(hl.outerRect),
    );

    canvas.drawRRect(
      rr.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.rimTop, pal.rimBottom],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassPainter old) =>
      old.kind != kind || old.pressed != pressed || old.radius != radius || old.pal != pal;
}

/// The frosted sheet the keys sit on.
class PanelPainter extends CustomPainter {
  const PanelPainter(this.pal);
  final GlassPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(28);
    final rrect = RRect.fromLTRBAndCorners(0, 0, size.width, size.height + 40, topLeft: r, topRight: r);
    final rect = Offset.zero & size;
    canvas.drawRRect(rrect, Paint()..color = pal.panelTint);
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: pal.panel,
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.rimTop, _w(0)],
          stops: const [0, 0.25],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(PanelPainter old) => old.pal != pal;
}

/// A soft light that blooms under the finger and fades out.
class GlowPainter extends CustomPainter {
  const GlowPainter(this.center, this.t);
  final Offset center;
  final double t; // 1 -> 0

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final circle = Rect.fromCircle(center: center, radius: 120);
    canvas.drawCircle(
      center,
      120,
      Paint()
        ..shader = RadialGradient(
          colors: [_w((80 * t).round()), _w(0)],
        ).createShader(circle),
    );
  }

  @override
  bool shouldRepaint(GlowPainter old) => old.t != t || old.center != center;
}

/// Caches laid-out text/icon painters so painting stays cheap.
class TextCache {
  final Map<String, TextPainter> _m = {};

  TextPainter text(String s, double size, Color c, {FontWeight weight = FontWeight.w500}) {
    final k = 't|$s|$size|${c.hashCode}|${weight.index}';
    return _m.putIfAbsent(k, () {
      return TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            color: c,
            fontSize: size,
            fontWeight: weight,
            decoration: TextDecoration.none,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
    });
  }

  TextPainter icon(IconData i, double size, Color c) {
    final k = 'i|${i.codePoint}|$size|${c.hashCode}';
    return _m.putIfAbsent(k, () {
      return TextPainter(
        text: TextSpan(
          text: String.fromCharCode(i.codePoint),
          style: TextStyle(
            fontFamily: i.fontFamily,
            package: i.fontPackage,
            color: c,
            fontSize: size,
            decoration: TextDecoration.none,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  void paintCentered(Canvas canvas, TextPainter tp, Offset center) {
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void clear() => _m.clear();
}
