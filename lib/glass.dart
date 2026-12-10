import 'package:flutter/material.dart';

enum GlassKind { normal, special, accent, active, pressed }

const _white = 255;

Color _w(int a) => Color.fromARGB(a, _white, _white, _white);

/// A single liquid-glass tile: soft outer shadow, translucent gradient body,
/// specular highlight on the upper half and a light-catching gradient rim.
class GlassPainter extends CustomPainter {
  const GlassPainter({required this.kind, this.pressed = false, this.radius = 11});

  final GlassKind kind;
  final bool pressed;
  final double radius;

  List<Color> get _fill {
    if (pressed || kind == GlassKind.pressed) {
      return [_w(170), _w(80)];
    }
    switch (kind) {
      case GlassKind.special:
        return const [Color.fromARGB(64, 175, 210, 255), Color.fromARGB(24, 130, 170, 255)];
      case GlassKind.accent:
        return const [Color.fromARGB(200, 110, 180, 255), Color.fromARGB(130, 70, 110, 255)];
      case GlassKind.active:
        return [_w(150), _w(70)];
      default:
        return [_w(96), _w(34)];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // Shadow only outside the tile, so the glass itself stays clear.
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(24))
      ..addRRect(rr));
    canvas.drawRRect(
      rr.shift(const Offset(0, 1.5)),
      Paint()
        ..color = const Color(0x2E000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.restore();

    // Body
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _fill,
        ).createShader(rect),
    );

    // Specular highlight
    final hl = RRect.fromLTRBR(
        2.5, 1.5, size.width - 2.5, size.height * 0.55, Radius.circular(radius - 2));
    canvas.drawRRect(
      hl,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_w(120), _w(0)],
        ).createShader(hl.outerRect),
    );

    // Rim light
    canvas.drawRRect(
      rr.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_w(220), _w(36)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassPainter old) =>
      old.kind != kind || old.pressed != pressed || old.radius != radius;
}

/// The frosted sheet the keys sit on.
class PanelPainter extends CustomPainter {
  const PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(30);
    final rrect = RRect.fromLTRBAndCorners(0, 0, size.width, size.height + 40, topLeft: r, topRight: r);
    final rect = Offset.zero & size;

    canvas.drawRRect(rrect, Paint()..color = const Color(0x4E0E162E));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_w(70), _w(16)],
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
          colors: [_w(190), _w(0)],
          stops: const [0, 0.25],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(PanelPainter old) => false;
}

/// A soft light that blooms under the finger and fades out.
class GlowPainter extends CustomPainter {
  const GlowPainter(this.center, this.t);
  final Offset center;
  final double t; // 1 -> 0

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final circle = Rect.fromCircle(center: center, radius: 130);
    canvas.drawCircle(
      center,
      130,
      Paint()
        ..shader = RadialGradient(
          colors: [_w((90 * t).round()), _w(0)],
        ).createShader(circle),
    );
  }

  @override
  bool shouldRepaint(GlowPainter old) => old.t != t || old.center != center;
}
