import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';
import 'lexicon.dart';
import 'panels.dart';
import 'settings.dart';
import 'swipe.dart';
import 'vi_engine.dart';

/// Bridge to the native InputMethodService (GlassKeyboardService.kt).
const MethodChannel _ime = MethodChannel('glass_keyboard/ime');

void _c(String method, [Object? args]) {
  _ime.invokeMethod<void>(method, args).catchError((Object _) {});
}

final Lexicon _lex = Lexicon();
SwipeDecoder? _viDecoder;
SwipeDecoder? _enDecoder;

enum KT { char, shift, del, mode, symShift, globe, emoji, space, enter, spacer }

enum ShiftState { off, one, caps }

enum Panel { keys, emoji, edit }

class KeyDef {
  const KeyDef(this.label, {this.type = KT.char, this.weight = 1, this.alts = const []});
  final String label;
  final KT type;
  final double weight;
  final List<String> alts;
}

const Map<String, String> _topDigit = {
  'q': '1', 'w': '2', 'e': '3', 'r': '4', 't': '5', 'y': '6', 'u': '7', 'i': '8', 'o': '9', 'p': '0',
};

const Map<String, List<String>> _viAlts = {
  'a': ['à', 'á', 'ả', 'ã', 'ạ', 'ă', 'â'],
  'e': ['è', 'é', 'ẻ', 'ẽ', 'ẹ', 'ê'],
  'i': ['ì', 'í', 'ỉ', 'ĩ', 'ị'],
  'o': ['ò', 'ó', 'ỏ', 'õ', 'ọ', 'ô', 'ơ'],
  'u': ['ù', 'ú', 'ủ', 'ũ', 'ụ', 'ư'],
  'y': ['ỳ', 'ý', 'ỷ', 'ỹ', 'ỵ'],
  'd': ['đ'],
};

const Map<String, List<String>> _enAlts = {
  'a': ['à', 'á', 'â', 'ä', 'ã', 'å'],
  'e': ['è', 'é', 'ê', 'ë'],
  'i': ['ì', 'í', 'î', 'ï'],
  'o': ['ò', 'ó', 'ô', 'ö', 'õ'],
  'u': ['ù', 'ú', 'û', 'ü'],
  'c': ['ç'],
  'n': ['ñ'],
  's': ['ß'],
};

List<String> _letterAlts(String l, bool vi, bool numberRow) {
  final out = <String>[];
  final d = _topDigit[l];
  if (d != null && !numberRow) out.add(d);
  out.addAll((vi ? _viAlts : _enAlts)[l] ?? const []);
  return out;
}

List<List<KeyDef>> buildRows({
  required bool symbols,
  required bool sym2,
  required bool numberRow,
  required bool vi,
}) {
  List<KeyDef> plain(String s) => s.split('').map((c) => KeyDef(c)).toList();
  List<KeyDef> letters(String s) =>
      s.split('').map((c) => KeyDef(c, alts: _letterAlts(c, vi, numberRow))).toList();

  final bottom = <KeyDef>[
    const KeyDef('', type: KT.mode, weight: 1.3),
    const KeyDef('', type: KT.globe),
    const KeyDef('', type: KT.emoji),
    const KeyDef(',', weight: .9),
    const KeyDef('', type: KT.space, weight: 3.5),
    const KeyDef('.', weight: .9, alts: ['?', '!', ':', ';', '…', '-', '\'', '"']),
    const KeyDef('', type: KT.enter, weight: 1.4),
  ];

  if (!symbols) {
    return [
      if (numberRow) plain('1234567890'),
      letters('qwertyuiop'),
      [const KeyDef('', type: KT.spacer, weight: .5), ...letters('asdfghjkl'), const KeyDef('', type: KT.spacer, weight: .5)],
      [const KeyDef('', type: KT.shift, weight: 1.5), ...letters('zxcvbnm'), const KeyDef('', type: KT.del, weight: 1.5)],
      bottom,
    ];
  }
  if (!sym2) {
    return [
      plain('1234567890'),
      plain('@#₫_&-+()/'),
      [const KeyDef('=\\<', type: KT.symShift, weight: 1.5), ...plain('*"\':;!?'), const KeyDef('', type: KT.del, weight: 1.5)],
      bottom,
    ];
  }
  return [
    plain('~`|•√π÷×¶>'),
    plain('£€\$¢^°={}\\'),
    [const KeyDef('?123', type: KT.symShift, weight: 1.5), ...plain('%©®™[]<'), const KeyDef('', type: KT.del, weight: 1.5)],
    bottom,
  ];
}

class _Vis {
  _Vis(this.def, this.cell, this.tile, this.kind, {this.text, this.icon, this.size = 22, this.sub = false});
  final KeyDef def;
  final Rect cell;
  final Rect tile;
  final GlassKind kind;
  final String? text;
  final IconData? icon;
  final double size;
  final bool sub;
}

class _Ptr {
  _Ptr(this.id, this.vis, this.start) : pos = start;
  final int id;
  final _Vis vis;
  final Offset start;
  Offset pos;
  final List<Offset> path = [];
  final Set<String> hits = {};
  bool swiping = false;
  bool popup = false;
  bool drag = false;
  int popupSel = -1;
  List<String> alts = const [];
  Timer? lp;
  double lastX = 0;
}

class _Tick extends ChangeNotifier {
  void bump() => notifyListeners();
}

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
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.noScaling),
        child: child!,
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

class _GlassKeyboardState extends State<GlassKeyboard> with SingleTickerProviderStateMixin {
  // ---- settings & environment
  KbSettings s = KbSettings();
  final ViEngine _engine = ViEngine();
  bool _sysDark = true;
  bool _plain = false;
  bool _incognito = false;
  int _enterAction = 0;
  String _clip = '';
  double _padL = 3, _padR = 3, _padB = 8;
  bool _landscape = false, _tablet = false;
  double _sentH = -1;
  Map<String, String> _shortcuts = {};
  bool _clipChip = false;

  // ---- typing state
  bool _symbols = false;
  bool _sym2 = false;
  ShiftState _shift = ShiftState.off;
  DateTime _lastShiftTap = DateTime.fromMillisecondsSinceEpoch(0);
  Panel _panel = Panel.keys;
  bool _toolbarManual = false;
  String _tail = '';
  String _lastWord = '';
  String _enBuf = '';
  List<String> _chips = [];
  List<String> _swipeAlt = [];
  int _swipeLen = 0;
  Map<String, int> _user = {};
  bool _userDirty = false;
  int _learnCount = 0;
  List<String> _recent = [];

  // ---- layout / interaction
  final TextCache _tc = TextCache();
  final _Tick _tick = _Tick();
  late final AnimationController _glow;
  final Map<int, _Ptr> _ptrs = {};
  List<_Vis> _vis = [];
  Map<String, Pt> _centers = {};
  double _keyW = 36;
  String _sig = '';
  int _ver = 0;
  Rect _area = Rect.zero;
  Offset _glowC = Offset.zero;
  Timer? _repeat;

  bool get _viMode => s.lang == 'vi' && !_plain;
  bool get _dark => s.theme == 'dark' || (s.theme == 'auto' && _sysDark);
  GlassPalette? _palCache;
  String _palKey = '';
  GlassPalette get _pal {
    final k = '$_dark|${s.accent}|${s.frost}';
    if (k != _palKey || _palCache == null) {
      _palKey = k;
      _palCache = paletteFor(dark: _dark, accent: s.accent, frost: s.frost);
    }
    return _palCache!;
  }

  double get _radius => s.radius == 'small' ? 9 : (s.radius == 'large' ? 19 : 13);
  double get _barH => s.strip ? 44 : 18;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 550), value: 1);
    _ime.setMethodCallHandler(_onNative);
    // The service may have sent `startInput` before this handler existed.
    _ime.invokeMapMethod<dynamic, dynamic>('getState').then((m) {
      if (m != null && mounted) _onStart(m);
    }).catchError((Object _) {});
  }

  @override
  void dispose() {
    _stopRepeat();
    for (final p in _ptrs.values) {
      p.lp?.cancel();
    }
    _glow.dispose();
    _ime.setMethodCallHandler(null);
    super.dispose();
  }

  // ======================================================== native messages

  Future<dynamic> _onNative(MethodCall call) async {
    switch (call.method) {
      case 'startInput':
        _onStart(Map<dynamic, dynamic>.from(call.arguments as Map));
        break;
      case 'metrics':
        _sentH = -1;
        setState(() => _applyMetrics(Map<dynamic, dynamic>.from(call.arguments as Map)));
        break;
      case 'resetComposing':
        _engine.reset();
        _enBuf = '';
        setState(_refreshChips);
        break;
      case 'windowHidden':
        _flush();
        break;
    }
    return null;
  }

  void _applyMetrics(Map<dynamic, dynamic> a) {
    _sysDark = a['dark'] != false;
    _padL = (a['padL'] as num?)?.toDouble() ?? _padL;
    _padR = (a['padR'] as num?)?.toDouble() ?? _padR;
    _padB = (a['padB'] as num?)?.toDouble() ?? _padB;
    _landscape = a['landscape'] == true;
    _tablet = a['tablet'] == true;
  }

  void _onStart(Map<dynamic, dynamic> a) {
    final raw = (a['prefs'] as Map?) ?? const {};
    final prefs = <String, String>{for (final e in raw.entries) '${e.key}': '${e.value}'};
    s = KbSettings.fromMap(prefs);
    _engine.method = s.method == 'vni' ? ViMethod.vni : ViMethod.telex;
    _engine.oldStyle = s.toneStyle == 'old';
    _loadUser(prefs['userdict']);
    _recent = (prefs['recentEmoji'] ?? '').split(' ').where((e) => e.isNotEmpty).toList();
    _shortcuts = {};
    try {
      final sc = prefs['shortcuts'];
      if (sc != null && sc.isNotEmpty) {
        final m = jsonDecode(sc) as Map<String, dynamic>;
        _shortcuts = {for (final e in m.entries) e.key.toLowerCase(): '${e.value}'};
      }
    } catch (_) {}
    _sentH = -1;
    _plain = a['plain'] == true;
    _incognito = a['incognito'] == true;
    _enterAction = (a['enterAction'] as num?)?.toInt() ?? 0;
    _clip = (a['clip'] as String?) ?? '';
    final caps = (a['capsMode'] as num?)?.toInt() ?? 0;
    setState(() {
      _applyMetrics(a);
      _engine.reset();
      _enBuf = '';
      _lastWord = '';
      _tail = '';
      _swipeAlt = [];
      _symbols = a['numeric'] == true;
      _sym2 = false;
      _panel = Panel.keys;
      _toolbarManual = false;
      _shift = (s.autoCap && !_plain && caps != 0) ? ShiftState.one : ShiftState.off;
      _refreshChips();
    });
  }

  void _loadUser(String? json) {
    _user = {};
    if (json == null || json.isEmpty) return;
    try {
      final m = jsonDecode(json) as Map<String, dynamic>;
      _user = {for (final e in m.entries) e.key: (e.value as num).toInt()};
    } catch (_) {}
  }

  void _flush() {
    if (_userDirty) {
      if (_user.length > 800) {
        final keys = _user.keys.toList()..sort((a, b) => _user[b]!.compareTo(_user[a]!));
        _user = {for (final k in keys.take(600)) k: _user[k]!};
      }
      _c('setPref', {'key': 'userdict', 'value': jsonEncode(_user)});
      _userDirty = false;
    }
  }

  void _setPref(String k, String v) => _c('setPref', {'key': k, 'value': v});

  // ================================================================ typing

  void _learn(String w) {
    if (_incognito || !s.suggest) return;
    final t = w.toLowerCase();
    if (t.length < 2 || !RegExp(r'^\p{L}+$', unicode: true).hasMatch(t)) return;
    _user[t] = (_user[t] ?? 0) + 1;
    _userDirty = true;
    _learnCount++;
    if (_learnCount % 8 == 0) _flush();
  }

  String _trimTail(String t) => t.length > 4 ? t.substring(t.length - 4) : t;

  void _commitComposing() {
    if (_engine.isComposing) {
      final t = _engine.text;
      _c('commit', t);
      _tail = _trimTail(_tail + t);
      _lastWord = t.toLowerCase();
      _learn(t);
      _engine.reset();
    } else if (_enBuf.isNotEmpty) {
      _lastWord = _enBuf.toLowerCase();
      _learn(_enBuf);
      _enBuf = '';
    }
  }

  void _afterTextChange() {
    if (s.autoCap && !_plain && _shift == ShiftState.off && RegExp(r'([.!?]\s|\n)$').hasMatch(_tail)) {
      _shift = ShiftState.one;
    }
    _refreshChips();
    setState(() {});
  }

  void _insert(String t) {
    _commitComposing();
    _c('text', t);
    _tail = _trimTail(_tail + t);
    _swipeAlt = [];
    _afterTextChange();
  }

  void _useShiftOnce() {
    if (_shift == ShiftState.one) _shift = ShiftState.off;
  }

  String _cased(String ch) {
    final isLetter = ch.toLowerCase() != ch.toUpperCase();
    return (_shift != ShiftState.off && isLetter) ? ch.toUpperCase() : ch;
  }

  void _typeChar(String ch) {
    _swipeAlt = [];
    final isLetter = ch.toLowerCase() != ch.toUpperCase();
    if (_viMode) {
      if (_engine.feed(ch)) {
        _c('compose', _engine.text);
        _useShiftOnce();
        _refreshChips();
        setState(() {});
        return;
      }
    } else if (!_plain && isLetter) {
      _enBuf += ch;
      _c('text', ch);
      _tail = _trimTail(_tail + ch);
      _useShiftOnce();
      _refreshChips();
      setState(() {});
      return;
    }
    _insert(ch);
    _useShiftOnce();
    setState(() {});
  }

  void _typeAlt(String alt) {
    final a = _cased(alt);
    if (_viMode && _engine.appendComposed(a)) {
      _swipeAlt = [];
      _c('compose', _engine.text);
      _useShiftOnce();
      _refreshChips();
      setState(() {});
      return;
    }
    _insert(a);
    _useShiftOnce();
    setState(() {});
  }

  bool _expandShortcut() {
    if (_shortcuts.isEmpty || _plain) return false;
    final typed = _engine.isComposing ? _engine.text : _enBuf;
    if (typed.isEmpty) return false;
    final ex = _shortcuts[typed.toLowerCase()];
    if (ex == null) return false;
    if (_engine.isComposing) {
      _c('commit', '$ex ');
      _engine.reset();
    } else {
      _c('deleteBefore', _enBuf.length);
      _c('text', '$ex ');
      _enBuf = '';
    }
    _tail = _trimTail('$_tail$ex ');
    _lastWord = '';
    _swipeAlt = [];
    _afterTextChange();
    return true;
  }

  void _space() {
    if (_expandShortcut()) return;
    final dbl = s.doubleSpace &&
        !_plain &&
        !_engine.isComposing &&
        _enBuf.isEmpty &&
        RegExp(r'[^\s.,!?;:]\s$').hasMatch(_tail);
    if (dbl) {
      _c('backspace');
      _tail = _tail.substring(0, _tail.length - 1);
      _insert('. ');
    } else {
      _insert(' ');
    }
    _useShiftOnce();
  }

  void _backspace() {
    if (_engine.isComposing) {
      _engine.backspace();
      _c('compose', _engine.text);
      if (!_engine.isComposing) _engine.reset();
    } else {
      _c('backspace');
      if (_enBuf.isNotEmpty) _enBuf = _enBuf.substring(0, _enBuf.length - 1);
      if (_tail.isNotEmpty) _tail = _tail.substring(0, _tail.length - 1);
      _swipeAlt = [];
    }
    _refreshChips();
    setState(() {});
  }

  void _enter() {
    _commitComposing();
    _c('enter');
    _tail = _trimTail('$_tail\n');
    _swipeAlt = [];
    _afterTextChange();
  }

  void _tap(KeyDef k) {
    switch (k.type) {
      case KT.char:
        _typeChar(_cased(k.label));
        break;
      case KT.space:
        _space();
        break;
      case KT.enter:
        _enter();
        break;
      case KT.shift:
        final now = DateTime.now();
        setState(() {
          if (now.difference(_lastShiftTap).inMilliseconds < 300) {
            _shift = ShiftState.caps;
          } else {
            _shift = _shift == ShiftState.off ? ShiftState.one : ShiftState.off;
          }
          _lastShiftTap = now;
        });
        break;
      case KT.mode:
        _commitComposing();
        setState(() {
          _symbols = !_symbols;
          _sym2 = false;
          _refreshChips();
        });
        break;
      case KT.symShift:
        setState(() => _sym2 = !_sym2);
        break;
      case KT.globe:
        _commitComposing();
        final next = s.lang == 'vi' ? 'en' : 'vi';
        setState(() {
          s.lang = next;
          _refreshChips();
        });
        _setPref('lang', next);
        break;
      case KT.emoji:
        _commitComposing();
        setState(() => _panel = Panel.emoji);
        break;
      case KT.del:
      case KT.spacer:
        break;
    }
  }

  // ============================================================ suggestions

  String _clipPreview() {
    final t = _clip.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > 24 ? '${t.substring(0, 24)}…' : t;
  }

  void _refreshChips() {
    _clipChip = false;
    _refreshChipsCore();
    if (_chips.isEmpty &&
        s.suggest &&
        s.clipSuggest &&
        !_plain &&
        !_incognito &&
        _clip.isNotEmpty &&
        !_engine.isComposing &&
        _enBuf.isEmpty) {
      _chips = [_clipPreview()];
      _clipChip = true;
    }
  }

  void _refreshChipsCore() {
    if (!s.suggest || _plain) {
      _chips = [];
      return;
    }
    final user = _incognito ? const <String, int>{} : _user;
    if (_engine.isComposing) {
      final t = _engine.text;
      _chips = [t, ..._lex.complete(t, viLang: true, user: user, max: 2)];
    } else if (_enBuf.isNotEmpty) {
      _chips = [_enBuf, ..._lex.complete(_enBuf, viLang: false, user: user, max: 2)];
    } else if (_swipeAlt.isNotEmpty) {
      _chips = _swipeAlt;
    } else if (_lastWord.isNotEmpty) {
      _chips = _lex.nextWords(_lastWord).take(3).toList();
    } else {
      _chips = [];
    }
  }

  void _pickChip(int i) {
    if (i >= _chips.length) return;
    final w = _chips[i];
    _c('sound', 'standard');
    if (_clipChip) {
      final t = _clip;
      _clip = '';
      _insert(t);
      return;
    }
    if (_swipeAlt.isNotEmpty && !_engine.isComposing && _enBuf.isEmpty) {
      _c('deleteBefore', _swipeLen);
      _c('text', '$w ');
      _swipeLen = w.length + 1;
      _lastWord = w.toLowerCase();
      setState(() {});
      return;
    }
    if (_engine.isComposing) {
      _c('commit', '$w ');
      _engine.reset();
    } else if (_enBuf.isNotEmpty) {
      _c('deleteBefore', _enBuf.length);
      _c('text', '$w ');
      _enBuf = '';
    } else {
      _c('text', '$w ');
    }
    _tail = _trimTail('$_tail$w ');
    _lastWord = w.toLowerCase();
    _learn(w);
    _swipeAlt = [];
    _afterTextChange();
  }

  // ============================================================== swipe typing

  SwipeDecoder get _decoder {
    if (_viMode) return _viDecoder ??= SwipeDecoder(_lex.vi);
    return _enDecoder ??= SwipeDecoder(_lex.en);
  }

  void _finishSwipe(List<Offset> path) {
    final cands = _decoder.decode(
      [for (final o in path) Pt(o.dx, o.dy)],
      _centers,
      _keyW,
    );
    if (cands.isEmpty) return;
    String cap(String w) => _shift != ShiftState.off ? w[0].toUpperCase() + w.substring(1) : w;
    final list = cands.map(cap).toList();
    _commitComposing();
    final best = list.first;
    _c('text', '$best ');
    _tail = _trimTail('$_tail$best ');
    _swipeAlt = list;
    _swipeLen = best.length + 1;
    _lastWord = best.toLowerCase();
    _learn(best);
    _useShiftOnce();
    _refreshChips();
    setState(() {});
  }

  // ================================================================ layout

  List<List<KeyDef>> get _rows => buildRows(
        symbols: _symbols,
        sym2: _sym2,
        numberRow: s.numberRow || (s.method == 'vni' && _viMode),
        vi: _viMode,
      );

  IconData _enterIcon() {
    switch (_enterAction) {
      case 2:
      case 5:
        return Icons.arrow_forward_rounded;
      case 3:
        return Icons.search_rounded;
      case 4:
        return Icons.send_rounded;
      case 6:
        return Icons.check_rounded;
      default:
        return Icons.keyboard_return_rounded;
    }
  }

  String _spaceLabel() {
    if (!_viMode) return s.lang == 'vi' ? 'Tiếng Việt' : 'English';
    return s.method == 'vni' ? 'Tiếng Việt · VNI' : 'Tiếng Việt · Telex';
  }

  void _layout(Size size) {
    final oneHand = s.oneHand != 'off' && size.width < 700;
    final kbW = oneHand ? size.width * 0.84 : size.width;
    final left = (oneHand && s.oneHand == 'right') ? size.width - kbW : 0.0;
    final area = Rect.fromLTRB(left + _padL, 4, left + kbW - _padR, size.height - _padB);
    final rows = _rows;
    final sig = '${size.width.round()}x${size.height.round()}|$_symbols|$_sym2|${rows.length}|'
        '${_shift.index}|$_enterAction|${s.oneHand}|$_dark|${s.method}|${s.lang}|$_plain|$_padL|$_padR|$_padB|$_radius|${s.accent}|${s.frost}';
    if (sig == _sig) return;
    _sig = sig;
    _area = area;
    final vis = <_Vis>[];
    final centers = <String, Pt>{};
    final unit = area.width / 10;
    final rowH = area.height / rows.length;
    for (int r = 0; r < rows.length; r++) {
      double x = area.left;
      for (final k in rows[r]) {
        final w = unit * k.weight;
        final cell = Rect.fromLTWH(x, area.top + r * rowH, w, rowH);
        x += w;
        if (k.type == KT.spacer) {
          vis.add(_Vis(k, cell, cell, GlassKind.normal));
          continue;
        }
        final tile = cell.deflate(3);
        GlassKind kind = GlassKind.normal;
        String? text;
        IconData? icon;
        double fs = 22;
        bool sub = false;
        switch (k.type) {
          case KT.char:
            text = _cased(k.label);
            if (k.label.length == 1 && RegExp(r'[a-z]').hasMatch(k.label) && !_symbols) {
              centers[k.label] = Pt(tile.center.dx, tile.center.dy);
            }
            break;
          case KT.shift:
            kind = _shift == ShiftState.off ? GlassKind.special : GlassKind.active;
            icon = _shift == ShiftState.caps ? Icons.keyboard_capslock_rounded : Icons.arrow_upward_rounded;
            fs = 24;
            break;
          case KT.del:
            kind = GlassKind.special;
            icon = Icons.backspace_outlined;
            break;
          case KT.mode:
            kind = GlassKind.special;
            text = _symbols ? 'ABC' : '?123';
            fs = 15;
            break;
          case KT.symShift:
            kind = GlassKind.special;
            text = k.label;
            fs = 15;
            break;
          case KT.globe:
            kind = GlassKind.special;
            icon = Icons.language_rounded;
            fs = 22;
            break;
          case KT.emoji:
            kind = GlassKind.special;
            icon = Icons.emoji_emotions_outlined;
            fs = 22;
            break;
          case KT.space:
            text = _spaceLabel();
            fs = 12;
            sub = true;
            break;
          case KT.enter:
            kind = GlassKind.accent;
            icon = _enterIcon();
            fs = 24;
            break;
          case KT.spacer:
            break;
        }
        vis.add(_Vis(k, cell, tile, kind, text: text, icon: icon, size: fs, sub: sub));
      }
    }
    _vis = vis;
    _centers = centers;
    _keyW = unit - 6;
    _ver++;
  }

  // ================================================================ touch

  _Vis? _hit(Offset p) {
    for (final v in _vis) {
      if (v.def.type != KT.spacer && v.cell.contains(p)) return v;
    }
    if (_vis.isEmpty) return null;
    final q = Offset(
      math.min(math.max(p.dx, _area.left + 1), _area.right - 1),
      math.min(math.max(p.dy, _area.top + 1), _area.bottom - 1),
    );
    for (final v in _vis) {
      if (v.def.type != KT.spacer && v.cell.contains(q)) return v;
    }
    return null;
  }

  void _feedback(_Vis v) {
    if (s.haptic) _c('haptic');
    if (s.sound) {
      final t = v.def.type;
      _c('sound', t == KT.space ? 'space' : (t == KT.del ? 'delete' : (t == KT.enter ? 'return' : 'standard')));
    }
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  void _onDown(PointerDownEvent e) {
    if (_ptrs.length >= 3) return;
    final v = _hit(e.localPosition);
    if (v == null) return;
    final p = _Ptr(e.pointer, v, e.localPosition);
    p.path.add(p.start);
    if (v.def.type == KT.char && v.def.label.length == 1 && RegExp(r'[a-z]').hasMatch(v.def.label)) {
      p.hits.add(v.def.label);
    }
    _ptrs[e.pointer] = p;
    _feedback(v);
    _glowC = v.tile.center;
    _glow.forward(from: 0);
    final t = v.def.type;
    if (t == KT.del) {
      _backspace();
      p.lp = Timer(const Duration(milliseconds: 380), () {
        _repeat = Timer.periodic(const Duration(milliseconds: 45), (_) => _backspace());
      });
    } else if (v.def.alts.isNotEmpty || t == KT.globe) {
      p.lp = Timer(Duration(milliseconds: s.longPressMs), () => _longPress(p));
    }
    _tick.bump();
  }

  void _longPress(_Ptr p) {
    if (!_ptrs.containsKey(p.id) || p.swiping || p.drag) return;
    if (p.vis.def.type == KT.globe) {
      p.drag = true;
      _c('showPicker');
      return;
    }
    p.popup = true;
    p.alts = p.vis.def.alts;
    p.popupSel = 0;
    if (s.haptic) _c('haptic');
    _tick.bump();
  }

  Rect _popupRect(_Ptr p) {
    const cw = 40.0;
    final width = p.alts.length * cw + 12;
    final left = math.max(2.0, math.min(p.vis.tile.center.dx - width / 2, _area.right + _padR - width - 2));
    return Rect.fromLTWH(left, p.vis.tile.top - 58, width, 52);
  }

  void _onMove(PointerMoveEvent e) {
    final p = _ptrs[e.pointer];
    if (p == null) return;
    p.pos = e.localPosition;
    if (p.path.length < 500) p.path.add(p.pos);

    if (p.popup) {
      final r = _popupRect(p);
      p.popupSel = ((p.pos.dx - r.left - 6) / 40).floor().clamp(0, p.alts.length - 1);
      _tick.bump();
      return;
    }

    final type = p.vis.def.type;
    if (type == KT.space && s.spaceCursor) {
      final dx = p.pos.dx - p.start.dx;
      if (!p.drag && dx.abs() > 22) {
        p.drag = true;
        p.lastX = p.pos.dx;
        p.lp?.cancel();
        _commitComposing();
      }
      if (p.drag) {
        const step = 16.0;
        final n = ((p.pos.dx - p.lastX) / step).truncate();
        if (n != 0) {
          _c('moveCursor', n);
          p.lastX += n * step;
          _swipeAlt = [];
          if (s.haptic) _c('haptic');
        }
      }
      _tick.bump();
      return;
    }

    if (type == KT.del) {
      final dx = p.pos.dx - p.start.dx;
      if (!p.drag && dx < -36) {
        p.drag = true;
        p.lastX = p.pos.dx;
        p.lp?.cancel();
        _stopRepeat();
      }
      if (p.drag) {
        const step = 40.0;
        final n = ((p.lastX - p.pos.dx) / step).truncate();
        for (int i = 0; i < n; i++) {
          if (_engine.isComposing || _enBuf.isNotEmpty) {
            _c('compose', '');
            _engine.reset();
            _enBuf = '';
          } else {
            _c('deleteWord');
          }
        }
        if (n > 0) {
          p.lastX -= n * step;
          _tail = '';
          _refreshChips();
          setState(() {});
        }
      }
      return;
    }

    if (!p.swiping && s.swipe && p.hits.isNotEmpty) {
      final hv = _hit(p.pos);
      if (hv != null &&
          hv.def.type == KT.char &&
          hv.def.label.length == 1 &&
          RegExp(r'[a-z]').hasMatch(hv.def.label)) {
        p.hits.add(hv.def.label);
      }
      if (p.hits.length >= 2 && (p.pos - p.start).distance > _keyW * 0.9) {
        p.swiping = true;
        p.lp?.cancel();
      }
    }
    _tick.bump();
  }

  void _onUp(PointerUpEvent e) {
    final p = _ptrs.remove(e.pointer);
    if (p == null) return;
    p.lp?.cancel();
    if (p.vis.def.type == KT.del) _stopRepeat();
    if (p.popup) {
      if (p.popupSel >= 0 && p.popupSel < p.alts.length) _typeAlt(p.alts[p.popupSel]);
    } else if (p.swiping) {
      _finishSwipe(p.path);
    } else if (!p.drag && p.vis.def.type != KT.del) {
      _tap(p.vis.def);
    }
    _tick.bump();
  }

  void _onCancel(PointerCancelEvent e) {
    final p = _ptrs.remove(e.pointer);
    p?.lp?.cancel();
    if (p != null && p.vis.def.type == KT.del) _stopRepeat();
    _tick.bump();
  }

  // ================================================================== build

  double _desiredHeight() {
    final rows = _rows.length;
    final scale = s.height == 'low' ? 0.88 : (s.height == 'high' ? 1.12 : 1.0);
    double row = _landscape ? 34.0 : 50.0;
    if (_tablet) row += _landscape ? 10 : 6;
    return (_barH + 4 + rows * row * scale + _padB).roundToDouble();
  }

  void _syncHeight() {
    final h = _desiredHeight();
    if (h != _sentH) {
      _sentH = h;
      _c('setHeight', h);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = _pal;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncHeight();
    });
    return LayoutBuilder(builder: (ctx, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: PanelPainter(pal))),
          Positioned(left: 0, right: 0, top: 0, height: _barH, child: _bar(pal, size.width)),
          Positioned(
            left: 0,
            right: 0,
            top: _barH,
            bottom: 0,
            child: _body(Size(size.width, math.max(0, size.height - _barH)), pal),
          ),
        ],
      );
    });
  }

  Widget _body(Size size, GlassPalette pal) {
    switch (_panel) {
      case Panel.emoji:
        return Padding(
          padding: EdgeInsets.fromLTRB(_padL, 0, _padR, _padB),
          child: EmojiPanel(
            pal: pal,
            recent: _recent,
            onPick: _pickEmoji,
            onBack: () => setState(() => _panel = Panel.keys),
            onDelete: _backspace,
          ),
        );
      case Panel.edit:
        return Padding(
          padding: EdgeInsets.fromLTRB(_padL, 0, _padR, _padB),
          child: EditPanel(
            pal: pal,
            onAction: (a) {
              _commitComposing();
              _c(a == 'deleteWord' ? 'deleteWord' : 'editAction', a == 'deleteWord' ? null : a);
              _tail = '';
              _refreshChips();
              if (s.haptic) _c('haptic');
            },
            onBack: () => setState(() => _panel = Panel.keys),
          ),
        );
      case Panel.keys:
        return _keysBody(size, pal);
    }
  }

  void _pickEmoji(String e) {
    _insert(e);
    _recent = [e, ..._recent.where((x) => x != e)].take(32).toList();
    _setPref('recentEmoji', _recent.join(' '));
    if (s.haptic) _c('haptic');
  }

  Widget _keysBody(Size size, GlassPalette pal) {
    _layout(size);
    final oneHand = s.oneHand != 'off' && size.width < 700;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onDown,
            onPointerMove: _onMove,
            onPointerUp: _onUp,
            onPointerCancel: _onCancel,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _KeysPainter(_vis, pal, _tc, _ver, _radius)),
                  ),
                ),
                for (final v in _vis)
                  if (v.def.type != KT.spacer)
                    Positioned.fromRect(
                      rect: v.tile,
                      child: Semantics(
                        button: true,
                        label: _semLabel(v),
                        onTap: () => _tap(v.def),
                        child: const SizedBox.expand(),
                      ),
                    ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _OverlayPainter(this, pal, Listenable.merge([_tick, _glow])),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (oneHand) _oneHandStrip(size, pal),
      ],
    );
  }

  String _semLabel(_Vis v) {
    switch (v.def.type) {
      case KT.char:
        return v.def.label;
      case KT.shift:
        return 'Shift';
      case KT.del:
        return 'Xóa';
      case KT.mode:
        return _symbols ? 'Chữ cái' : 'Số và ký hiệu';
      case KT.symShift:
        return 'Trang ký hiệu';
      case KT.globe:
        return 'Đổi ngôn ngữ';
      case KT.emoji:
        return 'Emoji';
      case KT.space:
        return 'Dấu cách';
      case KT.enter:
        return 'Enter';
      case KT.spacer:
        return '';
    }
  }

  Widget _oneHandStrip(Size size, GlassPalette pal) {
    final right = s.oneHand == 'left'; // strip sits on the free side
    final w = size.width * 0.16;
    return Positioned(
      top: 4,
      bottom: _padB,
      left: right ? null : 0,
      right: right ? 0 : null,
      width: w,
      child: Column(
        children: [
          Expanded(
            child: BarBtn(
              icon: Icons.open_in_full_rounded,
              pal: pal,
              width: w,
              label: 'Toàn màn hình',
              onTap: () {
                setState(() => s.oneHand = 'off');
                _setPref('oneHand', 'off');
              },
            ),
          ),
          Expanded(
            child: BarBtn(
              icon: Icons.swap_horiz_rounded,
              pal: pal,
              width: w,
              label: 'Đổi bên',
              onTap: () {
                final n = s.oneHand == 'left' ? 'right' : 'left';
                setState(() => s.oneHand = n);
                _setPref('oneHand', n);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ top bar

  void _setStrip(bool v) {
    setState(() => s.strip = v);
    _setPref('strip', '$v');
  }

  Widget _bar(GlassPalette pal, double width) {
    if (!s.strip) {
      // Collapsed: only a slim handle. Tap or swipe up to bring the strip back.
      return Semantics(
        button: true,
        label: 'Hiện dải gợi ý',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setStrip(true),
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) < -150) _setStrip(true);
          },
          child: Center(
            child: Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(color: pal.sub, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        ),
      );
    }
    final showChips = _chips.isNotEmpty && !_toolbarManual;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 250) _setStrip(false); // swipe down to hide
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(_padL + 4, 6, _padR + 4, 2),
        child: Row(
          children: [
            if (_chips.isNotEmpty)
              BarBtn(
                icon: showChips ? Icons.apps_rounded : Icons.short_text_rounded,
                pal: pal,
                label: 'Công cụ',
                width: 40,
                onTap: () => setState(() => _toolbarManual = !_toolbarManual),
              ),
            Expanded(child: showChips ? _chipRow(pal) : _toolbar(pal)),
          ],
        ),
      ),
    );
  }

  Widget _chipRow(GlassPalette pal) {
    final n = math.min(_chips.length, 3);
    final typing = _engine.isComposing || _enBuf.isNotEmpty;
    return Row(
      children: [
        for (int i = 0; i < n; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pickChip(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                child: CustomPaint(
                  painter: GlassPainter(
                    kind: (i == 0 && typing) ? GlassKind.active : GlassKind.normal,
                    pal: pal,
                    radius: 17,
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_clipChip)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(Icons.content_paste_rounded, size: 16, color: pal.sub),
                          ),
                        Flexible(
                          child: Text(
                            _chips[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.text,
                              fontSize: 16,
                              fontWeight: (i == 0 && typing) ? FontWeight.w600 : FontWeight.w400,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _toolbar(GlassPalette pal) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        BarBtn(
          icon: Icons.emoji_emotions_outlined,
          pal: pal,
          width: 38,
          label: 'Emoji',
          onTap: () {
            _commitComposing();
            setState(() => _panel = Panel.emoji);
          },
        ),
        BarBtn(
          icon: Icons.content_paste_rounded,
          pal: pal,
          width: 38,
          label: 'Dán',
          enabled: _clip.isNotEmpty,
          onTap: () => _insert(_clip),
        ),
        BarBtn(
          icon: Icons.edit_note_rounded,
          pal: pal,
          width: 38,
          label: 'Chỉnh sửa văn bản',
          onTap: () {
            _commitComposing();
            setState(() => _panel = Panel.edit);
          },
        ),
        BarBtn(
          icon: Icons.swap_horiz_rounded,
          pal: pal,
          width: 38,
          label: 'Chế độ một tay',
          onTap: () {
            final n = s.oneHand == 'off' ? 'right' : (s.oneHand == 'right' ? 'left' : 'off');
            setState(() => s.oneHand = n);
            _setPref('oneHand', n);
          },
        ),
        BarBtn(
          icon: Icons.settings_outlined,
          pal: pal,
          width: 38,
          label: 'Cài đặt',
          onTap: () => _c('openSettings'),
        ),
        BarBtn(
          icon: Icons.keyboard_hide_outlined,
          pal: pal,
          width: 38,
          label: 'Ẩn bàn phím',
          onTap: () => _c('hide'),
        ),
        BarBtn(
          icon: Icons.expand_more_rounded,
          pal: pal,
          width: 38,
          label: 'Ẩn dải gợi ý',
          onTap: () => _setStrip(false),
        ),
      ],
    );
  }
}

// ===================================================================== painters

void _paintContent(Canvas canvas, _Vis v, GlassPalette pal, TextCache tc, {double scale = 1}) {
  final color = v.kind == GlassKind.accent ? const Color(0xFFFFFFFF) : (v.sub ? pal.sub : pal.text);
  TextPainter? tp;
  if (v.icon != null) {
    tp = tc.icon(v.icon!, v.size * scale, color);
  } else if (v.text != null && v.text!.isNotEmpty) {
    tp = tc.text(v.text!, v.size * scale, color);
  }
  if (tp != null) {
    var c = v.tile.center;
    if (v.def.type == KT.char && (v.def.label == ',' || v.def.label == '.')) {
      c = c.translate(0, -v.size * 0.3);
    }
    tc.paintCentered(canvas, tp, c);
  }
}

class _KeysPainter extends CustomPainter {
  _KeysPainter(this.vis, this.pal, this.tc, this.version, this.radius);
  final double radius;
  final List<_Vis> vis;
  final GlassPalette pal;
  final TextCache tc;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    for (final v in vis) {
      if (v.def.type == KT.spacer) continue;
      canvas.save();
      canvas.translate(v.tile.left, v.tile.top);
      GlassPainter(kind: v.kind, pal: pal, radius: radius).paint(canvas, v.tile.size);
      canvas.restore();
      _paintContent(canvas, v, pal, tc);
    }
  }

  @override
  bool shouldRepaint(_KeysPainter old) => old.version != version || old.pal != pal || old.radius != radius;
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.st, this.pal, Listenable repaint) : super(repaint: repaint);
  final _GlassKeyboardState st;
  final GlassPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final g = st._glow.value;
    if (g < 1) GlowPainter(st._glowC, 1 - g).paint(canvas, size);

    for (final p in st._ptrs.values) {
      if (p.swiping) {
        _trail(canvas, p.path);
        continue;
      }
      final v = p.vis;
      canvas.save();
      canvas.translate(v.tile.left, v.tile.top);
      GlassPainter(kind: GlassKind.pressed, pal: pal, radius: st._radius).paint(canvas, v.tile.size);
      canvas.restore();
      _paintContent(canvas, v, pal, st._tc);

      if (v.def.type == KT.char && !p.popup && !p.drag) _lens(canvas, v);
      if (p.popup) _popup(canvas, p);
    }
  }

  void _lens(Canvas canvas, _Vis v) {
    final r = Rect.fromCenter(
      center: v.tile.center.translate(0, -v.tile.height * 0.55),
      width: v.tile.width * 1.3,
      height: v.tile.height * 1.15,
    );
    canvas.save();
    canvas.translate(r.left, r.top);
    GlassPainter(kind: GlassKind.pressed, pal: pal, radius: st._radius + 3).paint(canvas, r.size);
    canvas.restore();
    final tp = st._tc.text(v.text ?? '', 30, pal.text);
    st._tc.paintCentered(canvas, tp, r.center);
  }

  void _popup(Canvas canvas, _Ptr p) {
    final r = st._popupRect(p);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(16));
    canvas.drawRRect(rr, Paint()..color = pal.popup);
    canvas.drawRRect(
      rr.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.rimBottom,
    );
    for (int i = 0; i < p.alts.length; i++) {
      final cell = Rect.fromLTWH(r.left + 6 + i * 40.0, r.top + 6, 40, 40);
      if (i == p.popupSel) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(cell, const Radius.circular(10)),
          Paint()..color = pal.accentSolid,
        );
      }
      final tp = st._tc.text(
        p.alts[i],
        22,
        i == p.popupSel ? const Color(0xFFFFFFFF) : pal.text,
      );
      st._tc.paintCentered(canvas, tp, cell.center);
    }
  }

  void _trail(Canvas canvas, List<Offset> pts) {
    if (pts.length < 2) return;
    final start = math.max(0, pts.length - 80);
    final path = Path()..moveTo(pts[start].dx, pts[start].dy);
    for (int i = start + 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = pal.accent[0]
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xEEFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => true;
}
