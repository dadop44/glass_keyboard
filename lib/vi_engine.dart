// Vietnamese typing engine (Telex + VNI). Pure Dart, no Flutter imports.
//
// The engine keeps the letters of the word being typed plus ONE word-level tone
// and renders them with correct tone placement. Typing the same modifier twice
// undoes it (aa -> â, aaa -> aa) like Unikey/Gboard.

enum ViMethod { telex, vni }

/// Rows are: plain, sắc, huyền, hỏi, ngã, nặng.
const List<String> _vowelForms = [
  'aáàảãạ',
  'ăắằẳẵặ',
  'âấầẩẫậ',
  'eéèẻẽẹ',
  'êếềểễệ',
  'iíìỉĩị',
  'oóòỏõọ',
  'ôốồổỗộ',
  'ơớờởỡợ',
  'uúùủũụ',
  'ưứừửữự',
  'yýỳỷỹỵ',
];

final Map<String, List<String>> _forms = {
  for (final s in _vowelForms) s[0]: s.split(''),
};

/// Any vowel form (e.g. 'ấ') -> its base letter incl. modifier ('â').
final Map<String, String> _baseOfChar = {
  for (final s in _vowelForms)
    for (final ch in s.split('')) ch: s[0],
};

final Map<String, int> _toneOfChar = {
  for (final s in _vowelForms)
    for (int i = 0; i < 6; i++) s[i]: i,
};

const Map<String, String> _asciiOf = {
  'ă': 'a', 'â': 'a', 'ê': 'e', 'ô': 'o', 'ơ': 'o', 'ư': 'u', 'đ': 'd',
};

const Set<String> _vowelBases = {
  'a', 'ă', 'â', 'e', 'ê', 'i', 'o', 'ô', 'ơ', 'u', 'ư', 'y',
};
const Set<String> _modified = {'ă', 'â', 'ê', 'ô', 'ơ', 'ư'};

/// Removes every Vietnamese diacritic: "Việt Nam" -> "viet nam" (lower-case).
String stripVi(String s) {
  final sb = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final base = _baseOfChar[ch] ?? ch;
    sb.write(_asciiOf[base] ?? base);
  }
  return sb.toString();
}

/// True if [s] contains any Vietnamese-specific diacritic.
bool hasViMarks(String s) {
  for (final ch in s.toLowerCase().split('')) {
    if (ch == 'đ') return true;
    final base = _baseOfChar[ch];
    if (base != null && (ch != base || _modified.contains(base))) return true;
  }
  return false;
}

class _Ch {
  _Ch(this.base, this.upper, [this.revert]);
  String base; // lower-case, may carry a modifier (â ă ê ô ơ ư đ)
  bool upper;
  String? revert; // letters restored when the modifier is undone ('' = remove)
}

class ViEngine {
  ViEngine({this.method = ViMethod.telex, this.oldStyle = true});

  ViMethod method;

  /// true: hòa, thủy (old style).  false: hoà, thuỷ (new style).
  bool oldStyle;

  final List<_Ch> _c = [];
  int _tone = 0;
  bool _literal = false;

  bool get isComposing => _c.isNotEmpty;
  int get length => _c.length;
  String get text => _render();

  void reset() {
    _c.clear();
    _tone = 0;
    _literal = false;
  }

  /// Removes the last typed letter. Returns the new text.
  String backspace() {
    if (_c.isNotEmpty) _c.removeLast();
    if (_c.isEmpty || !_hasVowel()) _tone = 0;
    _literal = false;
    return text;
  }

  /// Feeds one typed character. Returns true when it became part of the word
  /// (show [text]); false when the caller should commit the word and insert
  /// [key] itself (space, punctuation, digits that do nothing...).
  bool feed(String key) {
    if (key.isEmpty) return false;
    final lower = key.toLowerCase();
    final up = key != lower;
    if (!_literal) {
      final done = method == ViMethod.telex ? _telex(lower, up) : _vni(lower, up);
      if (done) return true;
    }
    if (_isLetter(lower)) {
      _c.add(_Ch(lower, up));
      return true;
    }
    return false;
  }

  /// Appends an already composed character such as 'ấ' (long-press popup).
  bool appendComposed(String ch) {
    final lower = ch.toLowerCase();
    if (lower == 'đ') {
      _c.add(_Ch('đ', ch != lower, 'd'));
      return true;
    }
    final base = _baseOfChar[lower];
    if (base == null) return false;
    _c.add(_Ch(base, ch != lower));
    final t = _toneOfChar[lower] ?? 0;
    if (t != 0) _tone = t;
    return true;
  }

  // ---------------------------------------------------------------- helpers

  static bool _isLetter(String s) => s.toLowerCase() != s.toUpperCase();

  bool _isVowelAt(int i) {
    final b = _c[i].base;
    if (!_vowelBases.contains(b)) return false;
    if (b == 'u' && i > 0 && _c[i - 1].base == 'q') return false; // qu-
    if (b == 'i' && i == 1 && _c[0].base == 'g') {
      // gi- followed by another vowel: the i belongs to the consonant
      if (i + 1 < _c.length && _vowelBases.contains(_c[i + 1].base)) return false;
    }
    return true;
  }

  bool _hasVowel() {
    for (int i = 0; i < _c.length; i++) {
      if (_isVowelAt(i)) return true;
    }
    return false;
  }

  void _addLiteral(String lower, bool up) {
    _literal = true;
    _c.add(_Ch(lower, up));
  }

  // ------------------------------------------------------------------ tone

  bool _applyTone(int t, String lower, bool up) {
    if (!_hasVowel()) return false;
    if (t == 0) {
      if (_tone == 0) return false;
      _tone = 0;
      return true;
    }
    if (_tone == t) {
      _tone = 0;
      _addLiteral(lower, up); // undo
      return true;
    }
    _tone = t;
    return true;
  }

  // ----------------------------------------------------------------- telex

  static const Map<String, int> _telexTone = {'s': 1, 'f': 2, 'r': 3, 'x': 4, 'j': 5, 'z': 0};

  bool _telex(String k, bool up) {
    final t = _telexTone[k];
    if (t != null) return _applyTone(t, k, up);
    switch (k) {
      case 'w':
        return _telexW(up);
      case 'd':
        return _telexD(up);
      case 'a':
      case 'e':
      case 'o':
        return _telexCirc(k, up);
    }
    return false;
  }

  bool _telexD(bool up) {
    if (_c.isEmpty) return false;
    final last = _c.last;
    if (last.base == 'd' && last.revert == null) {
      last.base = 'đ';
      last.revert = 'd';
      return true;
    }
    if (last.base == 'đ') {
      last.base = 'd';
      last.revert = null;
      _addLiteral('d', up);
      return true;
    }
    return false;
  }

  bool _telexCirc(String k, bool up) {
    if (_c.isEmpty) return false;
    final last = _c.last;
    const circ = {'a': 'â', 'e': 'ê', 'o': 'ô'};
    if (last.base == k && last.revert == null) {
      last.base = circ[k]!;
      last.revert = k;
      return true;
    }
    if (last.base == circ[k]) {
      last.base = k;
      last.revert = null;
      _addLiteral(k, up);
      return true;
    }
    return false;
  }

  bool _telexW(bool up) {
    int p = -1;
    for (int i = _c.length - 1; i >= 0; i--) {
      if (_isVowelAt(i)) {
        p = i;
        break;
      }
    }
    if (p == -1) {
      _c.add(_Ch('ư', up, '')); // standalone w -> ư
      return true;
    }
    final ch = _c[p];
    switch (ch.base) {
      case 'a':
        ch.base = 'ă';
        ch.revert = 'a';
        return true;
      case 'u':
        if (ch.revert != null) return false;
        ch.base = 'ư';
        ch.revert = 'u';
        return true;
      case 'o':
        _hornO(p);
        return true;
      case 'ă':
        ch.base = 'a';
        ch.revert = null;
        _addLiteral('w', up);
        return true;
      case 'ư':
        _undoHorn(p, up);
        return true;
      case 'ơ':
        if (p > 0 && _c[p - 1].base == 'ư' && _c[p - 1].revert == 'u') {
          _c[p - 1].base = 'u';
          _c[p - 1].revert = null;
        }
        ch.base = 'o';
        ch.revert = null;
        _addLiteral('w', up);
        return true;
    }
    return false;
  }

  void _hornO(int p) {
    // "uo" + horn -> "ươ" (but not after q: quơ)
    if (p > 0 && _c[p - 1].base == 'u' && _c[p - 1].revert == null &&
        !(p > 1 && _c[p - 2].base == 'q')) {
      _c[p - 1].base = 'ư';
      _c[p - 1].revert = 'u';
    }
    _c[p].base = 'ơ';
    _c[p].revert = 'o';
  }

  void _undoHorn(int p, bool up) {
    final rev = _c[p].revert;
    if (rev == null || rev.isEmpty) {
      _c.removeAt(p);
    } else {
      _c[p].base = rev;
      _c[p].revert = null;
    }
    _addLiteral('w', up);
  }

  // ------------------------------------------------------------------- vni

  bool _vni(String k, bool up) {
    switch (k) {
      case '1':
        return _applyTone(1, k, up);
      case '2':
        return _applyTone(2, k, up);
      case '3':
        return _applyTone(3, k, up);
      case '4':
        return _applyTone(4, k, up);
      case '5':
        return _applyTone(5, k, up);
      case '0':
        return _applyTone(0, k, up);
      case '6':
        return _vniMark(const {'a': 'â', 'e': 'ê', 'o': 'ô'}, k, up);
      case '7':
        return _vniHorn(k, up);
      case '8':
        return _vniMark(const {'a': 'ă'}, k, up);
      case '9':
        return _vniMark(const {'d': 'đ'}, k, up);
    }
    return false;
  }

  bool _vniMark(Map<String, String> to, String k, bool up) {
    for (int i = _c.length - 1; i >= 0; i--) {
      final b = _c[i].base;
      if (to.containsKey(b) && _c[i].revert == null) {
        _c[i].base = to[b]!;
        _c[i].revert = b;
        return true;
      }
      if (to.containsValue(b)) {
        _c[i].base = _c[i].revert ?? b;
        _c[i].revert = null;
        _addLiteral(k, up);
        return true;
      }
    }
    return false;
  }

  bool _vniHorn(String k, bool up) {
    for (int i = _c.length - 1; i >= 0; i--) {
      final b = _c[i].base;
      if (b == 'o' && _c[i].revert == null) {
        _hornO(i);
        return true;
      }
      if (b == 'u' && _c[i].revert == null && _isVowelAt(i)) {
        _c[i].base = 'ư';
        _c[i].revert = 'u';
        return true;
      }
      if (b == 'ơ' || b == 'ư') {
        if (b == 'ơ' && i > 0 && _c[i - 1].base == 'ư' && _c[i - 1].revert == 'u') {
          _c[i - 1].base = 'u';
          _c[i - 1].revert = null;
        }
        _c[i].base = _c[i].revert ?? (b == 'ơ' ? 'o' : 'u');
        _c[i].revert = null;
        _addLiteral(k, up);
        return true;
      }
    }
    return false;
  }

  // ---------------------------------------------------------------- render

  int _toneIndex() {
    final n = _c.length;
    int fv = -1;
    for (int i = 0; i < n; i++) {
      if (_isVowelAt(i)) {
        fv = i;
        break;
      }
    }
    if (fv < 0) return -1;
    int lv = fv;
    while (lv + 1 < n && _isVowelAt(lv + 1)) {
      lv++;
    }
    final len = lv - fv + 1;
    if (len == 1) return fv;
    for (int i = lv; i >= fv; i--) {
      if (_modified.contains(_c[i].base)) return i;
    }
    final hasFinal = lv < n - 1;
    if (len == 2) {
      if (hasFinal) return lv;
      final pair = _c[fv].base + _c[lv].base;
      if (pair == 'oa' || pair == 'oe' || pair == 'uy') return oldStyle ? fv : lv;
      return fv;
    }
    return fv + 1;
  }

  String _render() {
    if (_c.isEmpty) return '';
    final idx = _tone != 0 ? _toneIndex() : -1;
    final sb = StringBuffer();
    for (int i = 0; i < _c.length; i++) {
      var s = _c[i].base;
      if (i == idx) s = _forms[s]?[_tone] ?? s;
      sb.write(_c[i].upper ? s.toUpperCase() : s);
    }
    return sb.toString();
  }
}
