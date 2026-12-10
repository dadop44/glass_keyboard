import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';

/// Bridge to the native InputMethodService (see GlassKeyboardService.kt).
const _ime = MethodChannel('glass_keyboard/ime');

enum KT { char, shift, del, mode, space, enter, spacer }

enum ShiftState { off, one, caps }

class KeySpec {
  const KeySpec(this.label, [this.type = KT.char, this.weight = 1]);
  final String label;
  final KT type;
  final double weight;
}

List<KeySpec> _chars(String s) => s.split('').map((c) => KeySpec(c)).toList();

List<KeySpec> _bottom() => const [
      KeySpec('', KT.mode, 1.5),
      KeySpec(','),
      KeySpec('', KT.space, 5),
      KeySpec('.'),
      KeySpec('', KT.enter, 1.5),
    ];

final List<List<KeySpec>> _letterRows = [
  _chars('qwertyuiop'),
  [const KeySpec('', KT.spacer, .5), ..._chars('asdfghjkl'), const KeySpec('', KT.spacer, .5)],
  [const KeySpec('', KT.shift, 1.5), ..._chars('zxcvbnm'), const KeySpec('', KT.del, 1.5)],
  _bottom(),
];

final List<List<KeySpec>> _symbolRows = [
  _chars('1234567890'),
  _chars('@#\$%&-+()/'),
  [const KeySpec('~', KT.char, 1.5), ..._chars('*"\':;!?'), const KeySpec('', KT.del, 1.5)],
  _bottom(),
];

class KeyboardApp extends StatelessWidget {
  const KeyboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      color: Colors.transparent,
      theme: ThemeData(
        canvasColor: Colors.transparent,
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const Material(type: MaterialType.transparency, child: GlassKeyboard()),
    );
  }
}

class GlassKeyboard extends StatefulWidget {
  const GlassKeyboard({super.key});

  @override
  State<GlassKeyboard> createState() => _GlassKeyboardState();
}

class _GlassKeyboardState extends State<GlassKeyboard> {
  final _stackKey = GlobalKey();

  bool symbols = false;
  ShiftState shift = ShiftState.off;
  DateTime _lastShiftTap = DateTime.fromMillisecondsSinceEpoch(0);

  KeySpec? pressed;
  Rect? lensRect;
  String lensLabel = '';
  Offset? glow;
  int glowId = 0;

  Timer? _delay;
  Timer? _repeat;

  @override
  void initState() {
    super.initState();
    _ime.setMethodCallHandler((call) async {
      if (call.method == 'startInput') {
        final a = Map<dynamic, dynamic>.from(call.arguments as Map);
        setState(() {
          symbols = a['symbols'] == true;
          shift = a['shift'] == true ? ShiftState.one : ShiftState.off;
          pressed = null;
          lensRect = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _stopRepeat();
    _ime.setMethodCallHandler(null);
    super.dispose();
  }

  // ---- input -------------------------------------------------------------

  String _label(KeySpec k) {
    final isLetter = k.label.toUpperCase() != k.label.toLowerCase();
    return (shift != ShiftState.off && isLetter) ? k.label.toUpperCase() : k.label;
  }

  void _stopRepeat() {
    _delay?.cancel();
    _repeat?.cancel();
    _delay = null;
    _repeat = null;
  }

  void _down(KeySpec k, BuildContext keyContext) {
    final box = keyContext.findRenderObject() as RenderBox?;
    final root = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || root == null) return;
    final rect = (box.localToGlobal(Offset.zero, ancestor: root) & box.size).deflate(3);

    _ime.invokeMethod('haptic');
    setState(() {
      pressed = k;
      glow = rect.center;
      glowId++;
      if (k.type == KT.char) {
        lensRect = rect;
        lensLabel = _label(k);
      }
    });

    if (k.type == KT.del) {
      _ime.invokeMethod('backspace');
      _delay = Timer(const Duration(milliseconds: 380), () {
        _repeat = Timer.periodic(
            const Duration(milliseconds: 45), (_) => _ime.invokeMethod('backspace'));
      });
    }
  }

  void _up(KeySpec k) {
    if (k.type == KT.del) {
      _stopRepeat();
    } else {
      _commit(k);
    }
    setState(() {
      if (identical(pressed, k)) {
        pressed = null;
        lensRect = null;
      }
    });
  }

  void _cancel(KeySpec k) {
    _stopRepeat();
    setState(() {
      if (identical(pressed, k)) {
        pressed = null;
        lensRect = null;
      }
    });
  }

  void _commit(KeySpec k) {
    switch (k.type) {
      case KT.char:
        _ime.invokeMethod('text', _label(k));
        if (shift == ShiftState.one) shift = ShiftState.off;
      case KT.space:
        _ime.invokeMethod('text', ' ');
        if (shift == ShiftState.one) shift = ShiftState.off;
      case KT.shift:
        final now = DateTime.now();
        if (now.difference(_lastShiftTap).inMilliseconds < 300) {
          shift = ShiftState.caps;
        } else {
          shift = shift == ShiftState.off ? ShiftState.one : ShiftState.off;
        }
        _lastShiftTap = now;
      case KT.mode:
        symbols = !symbols;
      case KT.enter:
        _ime.invokeMethod('enter');
      case KT.del:
      case KT.spacer:
        break;
    }
  }

  // ---- ui ----------------------------------------------------------------

  GlassKind _kind(KeySpec k) {
    switch (k.type) {
      case KT.enter:
        return GlassKind.accent;
      case KT.shift:
        return shift == ShiftState.off ? GlassKind.special : GlassKind.active;
      case KT.del:
      case KT.mode:
        return GlassKind.special;
      default:
        return GlassKind.normal;
    }
  }

  TextStyle _ts(double size, {double alpha = 1}) => TextStyle(
        color: Colors.white.withValues(alpha: alpha),
        fontSize: size,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.none,
        shadows: const [Shadow(color: Color(0x5A000000), blurRadius: 2, offset: Offset(0, 1))],
      );

  Widget _content(KeySpec k) {
    switch (k.type) {
      case KT.char:
        return Text(_label(k), style: _ts(23));
      case KT.mode:
        return Text(symbols ? 'ABC' : '?123', style: _ts(15));
      case KT.space:
        return Text('space', style: _ts(13, alpha: .6));
      case KT.shift:
        return Icon(
          shift == ShiftState.caps ? Icons.keyboard_capslock_rounded : Icons.arrow_upward_rounded,
          color: Colors.white,
          size: 24,
        );
      case KT.del:
        return const Icon(Icons.backspace_outlined, color: Colors.white, size: 22);
      case KT.enter:
        return const Icon(Icons.keyboard_return_rounded, color: Colors.white, size: 24);
      case KT.spacer:
        return const SizedBox.shrink();
    }
  }

  Widget _key(KeySpec k) {
    return Builder(
      builder: (ctx) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _down(k, ctx),
        onPointerUp: (_) => _up(k),
        onPointerCancel: (_) => _cancel(k),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: CustomPaint(
            painter: GlassPainter(kind: _kind(k), pressed: identical(pressed, k)),
            child: Center(child: _content(k)),
          ),
        ),
      ),
    );
  }

  Widget _cell(KeySpec k) {
    final flex = (k.weight * 10).round();
    if (k.type == KT.spacer) return Spacer(flex: flex);
    return Expanded(flex: flex, child: _key(k));
  }

  @override
  Widget build(BuildContext context) {
    final rows = symbols ? _symbolRows : _letterRows;
    final lens = lensRect;

    return SizedBox.expand(
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: CustomPaint(painter: PanelPainter())),
          if (glow != null)
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(glowId),
                  tween: Tween(begin: 1, end: 0),
                  duration: const Duration(milliseconds: 600),
                  builder: (_, t, __) => CustomPaint(painter: GlowPainter(glow!, t)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(3, 9, 3, 17),
            child: Column(
              children: [
                for (final row in rows) Expanded(child: Row(children: [for (final k in row) _cell(k)])),
              ],
            ),
          ),
          // Magnifying "lens" for the pressed character key
          if (lens != null)
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: lens.center.translate(0, -6),
                width: lens.width * 1.3,
                height: lens.height * 1.15,
              ),
              child: IgnorePointer(
                child: CustomPaint(
                  painter: const GlassPainter(kind: GlassKind.pressed, radius: 13),
                  child: Center(child: Text(lensLabel, style: _ts(30))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
