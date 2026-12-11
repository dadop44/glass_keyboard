import 'package:flutter/material.dart';

Color _w(int a) => Color.fromARGB(a, 255, 255, 255);

enum GlassKind { normal, special, accent, active, pressed }

/// Accent colours offered in settings (r, g, b).
const Map<String, List<int>> accentColors = {
  'blue': [74, 140, 255],
  'purple': [150, 100, 255],
  'green': [52, 199, 130],
  'orange': [255, 149, 58],
  'pink': [255, 92, 150],
};

Color accentColorOf(String name) {
  final c = accentColors[name] ?? accentColors['blue']!;
  return Color.fromARGB(255, c[0], c[1], c[2]);
}

/// Builds the palette for a theme, accent colour and frost (panel opacity) level.
GlassPalette paletteFor({required bool dark, String accent = 'blue', String frost = 'normal'}) {
  final base = dark ? GlassPalette.darkGlass : GlassPalette.lightGlass;
  final c = accentColors[accent] ?? accentColors['blue']!;
  final r = c[0], g = c[1], b = c[2];
  final top = Color.fromARGB(dark ? 0xD0 : 0xEE, r, g, b);
  final bottom = Color.fromARGB(dark ? 0x96 : 0xD2, (r * 0.62).round(), (g * 0.62).round(), (b * 0.88).round());
  final int a;
  if (dark) {
    a = frost == 'clear' ? 0x2A : (frost == 'frosted' ? 0x8C : 0x4E);
  } else {
    a = frost == 'clear' ? 0x40 : (frost == 'frosted' ? 0xB4 : 0x6E);
  }
  final tint = dark ? Color.fromARGB(a, 0x0E, 0x16, 0x2E) : Color.fromARGB(a, 0xEC, 0xF2, 0xFF);
  return base.copyWith(panelTint: tint, accent: [top, bottom], accentSolid: Color.fromARGB(255, r, g, b));
}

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
    required this.accentSolid,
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
  final Color accentSolid;

  GlassPalette copyWith({Color? panelTint, List<Color>? accent, Color? accentSolid}) {
    return GlassPalette(
      dark: dark,
      text: text,
      sub: sub,
      panelTint: panelTint ?? this.panelTint,
      panel: panel,
      key: key,
      special: special,
      accent: accent ?? this.accent,
      active: active,
      pressed: pressed,
      rimTop: rimTop,
      rimBottom: rimBottom,
      highlight: highlight,
      shadow: shadow,
      popup: popup,
      accentSolid: accentSolid ?? this.accentSolid,
    );
  }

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
    accentSolid: Color(0xFF4A8CFF),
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
    accentSolid: Color(0xFF4A8CFF),
  );
}

/// One liquid-glass tile: soft outside shadow, translucent gradient body,
/// specular highlight on the upper half and a light-catching rim.
class GlassPainter extends CustomPainter {
  const GlassPainter({
    required this.kind,
    this.pal = GlassPalette.darkGlass,
    this.pressed = false,
    this.radius = 13,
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
    const r = Radius.circular(32);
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
