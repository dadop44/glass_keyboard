/// Keyboard preferences. Stored natively as strings (SharedPreferences) so the
/// settings app and the keyboard service share them.
class KbSettings {
  String lang = 'vi'; // vi | en
  String method = 'telex'; // telex | vni
  String toneStyle = 'old'; // old (hòa) | new (hoà)
  String theme = 'auto'; // auto | dark | light
  String height = 'normal'; // low | normal | high
  String oneHand = 'off'; // off | left | right
  String accent = 'blue'; // blue | purple | green | orange | pink
  String frost = 'normal'; // clear | normal | frosted
  String radius = 'medium'; // small | medium | large
  String longPress = 'normal'; // short | normal | long
  bool strip = true; // suggestion / tool strip visible
  bool clipSuggest = true;
  bool numberRow = false;
  bool haptic = true;
  bool sound = false;
  bool autoCap = true;
  bool suggest = true;
  bool swipe = true;
  bool spaceCursor = true;
  bool doubleSpace = true;

  KbSettings();

  int get longPressMs => longPress == 'short' ? 250 : (longPress == 'long' ? 480 : 340);

  Map<String, String> toMap() => {
        'lang': lang,
        'method': method,
        'toneStyle': toneStyle,
        'theme': theme,
        'height': height,
        'oneHand': oneHand,
        'accent': accent,
        'frost': frost,
        'radius': radius,
        'longPress': longPress,
        'strip': '$strip',
        'clipSuggest': '$clipSuggest',
        'numberRow': '$numberRow',
        'haptic': '$haptic',
        'sound': '$sound',
        'autoCap': '$autoCap',
        'suggest': '$suggest',
        'swipe': '$swipe',
        'spaceCursor': '$spaceCursor',
        'doubleSpace': '$doubleSpace',
      };

  static bool _b(String? v, bool d) => v == null ? d : v == 'true';

  factory KbSettings.fromMap(Map<String, String> m) {
    final s = KbSettings();
    s.lang = m['lang'] ?? s.lang;
    s.method = m['method'] ?? s.method;
    s.toneStyle = m['toneStyle'] ?? s.toneStyle;
    s.theme = m['theme'] ?? s.theme;
    s.height = m['height'] ?? s.height;
    s.oneHand = m['oneHand'] ?? s.oneHand;
    s.accent = m['accent'] ?? s.accent;
    s.frost = m['frost'] ?? s.frost;
    s.radius = m['radius'] ?? s.radius;
    s.longPress = m['longPress'] ?? s.longPress;
    s.strip = _b(m['strip'], s.strip);
    s.clipSuggest = _b(m['clipSuggest'], s.clipSuggest);
    s.numberRow = _b(m['numberRow'], s.numberRow);
    s.haptic = _b(m['haptic'], s.haptic);
    s.sound = _b(m['sound'], s.sound);
    s.autoCap = _b(m['autoCap'], s.autoCap);
    s.suggest = _b(m['suggest'], s.suggest);
    s.swipe = _b(m['swipe'], s.swipe);
    s.spaceCursor = _b(m['spaceCursor'], s.spaceCursor);
    s.doubleSpace = _b(m['doubleSpace'], s.doubleSpace);
    return s;
  }
}
