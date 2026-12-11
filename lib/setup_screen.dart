import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';
import 'settings.dart';

const MethodChannel _setup = MethodChannel('glass_keyboard/setup');

class SetupApp extends StatelessWidget {
  const SetupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Glass Keyboard',
      theme: ThemeData.dark(useMaterial3: true),
      home: const SetupScreen(),
    );
  }
}

const TextStyle _h = TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600);
const TextStyle _p = TextStyle(color: Color(0xCCFFFFFF), fontSize: 14, height: 1.35);
const TextStyle _label = TextStyle(
  color: Color(0xB3FFFFFF),
  fontSize: 12,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.1,
);

class _TabInfo {
  const _TabInfo(this.icon, this.name, this.title, this.subtitle);
  final IconData icon;
  final String name;
  final String title;
  final String subtitle;
}

const List<_TabInfo> _tabs = [
  _TabInfo(Icons.home_rounded, 'Tổng quan', 'Glass Keyboard', 'Bàn phím kính lỏng cho tiếng Việt'),
  _TabInfo(Icons.keyboard_rounded, 'Gõ phím', 'Gõ phím', 'Ngôn ngữ, kiểu gõ và gợi ý'),
  _TabInfo(Icons.palette_rounded, 'Giao diện', 'Giao diện', 'Màu sắc, kích thước và bố cục'),
  _TabInfo(Icons.swipe_rounded, 'Cử chỉ', 'Cử chỉ & phản hồi', 'Vuốt, nhấn giữ, rung và âm thanh'),
  _TabInfo(Icons.menu_book_rounded, 'Dữ liệu', 'Dữ liệu', 'Từ điển cá nhân, phím tắt và đặt lại'),
];

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> with WidgetsBindingObserver {
  KbSettings s = KbSettings();
  bool enabled = false;
  bool selected = false;
  int tab = 0;
  Map<String, int> words = {};
  Map<String, String> shortcuts = {};

  final TextEditingController _wordCtl = TextEditingController();
  final TextEditingController _scKey = TextEditingController();
  final TextEditingController _scVal = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wordCtl.dispose();
    _scKey.dispose();
    _scVal.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await _setup.invokeMapMethod<String, String>('getPrefs') ?? {};
      final st = await _setup.invokeMapMethod<String, bool>('status') ?? {};
      if (!mounted) return;
      setState(() {
        s = KbSettings.fromMap(prefs);
        enabled = st['enabled'] == true;
        selected = st['selected'] == true;
        words = _parseWords(prefs['userdict']);
        shortcuts = _parseShortcuts(prefs['shortcuts']);
      });
    } catch (_) {}
  }

  Map<String, int> _parseWords(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      final m = jsonDecode(json) as Map<String, dynamic>;
      return {for (final e in m.entries) e.key: (e.value as num).toInt()};
    } catch (_) {
      return {};
    }
  }

  Map<String, String> _parseShortcuts(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      final m = jsonDecode(json) as Map<String, dynamic>;
      return {for (final e in m.entries) e.key: '${e.value}'};
    } catch (_) {
      return {};
    }
  }

  void _pref(String k, String v) {
    _setup.invokeMethod<void>('setPref', {'key': k, 'value': v});
  }

  void _set(String k, String v, VoidCallback apply) {
    setState(apply);
    _pref(k, v);
  }

  void _toggle(String k, bool v, VoidCallback apply) => _set(k, '$v', apply);

  void _saveWords() => _pref('userdict', words.isEmpty ? '' : jsonEncode(words));
  void _saveShortcuts() => _pref('shortcuts', shortcuts.isEmpty ? '' : jsonEncode(shortcuts));

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  Future<void> _confirm(String title, String body, VoidCallback onYes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Đồng ý')),
        ],
      ),
    );
    if (ok == true) onYes();
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final info = _tabs[tab];
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B2B6B), Color(0xFF6A2C91), Color(0xFFE0567A), Color(0xFFFFA45B)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(info.title,
                          style: TextStyle(
                            fontSize: tab == 0 ? 30 : 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          )),
                      const SizedBox(height: 2),
                      Text(info.subtitle, style: _p),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: ListView(
                    key: ValueKey<int>(tab),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: _page(),
                  ),
                ),
              ),
              _NavBar(index: tab, onTap: (i) => setState(() => tab = i)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _page() {
    switch (tab) {
      case 0:
        return _overview();
      case 1:
        return _typing();
      case 2:
        return _look();
      case 3:
        return _gestures();
      default:
        return _data();
    }
  }

  // ------------------------------------------------------------ tab 0

  List<Widget> _overview() => [
        _Group(title: 'BẮT ĐẦU', children: [
          _Step(
            n: '1',
            title: 'Bật bàn phím',
            sub: 'Mở danh sách bàn phím và bật Glass Keyboard',
            done: enabled,
            onTap: () => _setup.invokeMethod<void>('openSettings'),
          ),
          _Step(
            n: '2',
            title: 'Chọn làm bàn phím đang dùng',
            sub: 'Chuyển sang Glass Keyboard khi nhập văn bản',
            done: selected,
            onTap: () => _setup.invokeMethod<void>('showPicker'),
          ),
        ]),
        _Group(title: 'THỬ GÕ', children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0x28FFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x66FFFFFF)),
            ),
            child: const TextField(
              minLines: 3,
              maxLines: 5,
              style: TextStyle(color: Colors.white, fontSize: 18),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Gõ thử tại đây…',
                hintStyle: TextStyle(color: Color(0x96FFFFFF)),
              ),
            ),
          ),
        ]),
        _Group(title: 'GÕ TELEX', children: const [
          Text(
            'aa → â   aw → ă   ee → ê   oo → ô   ow → ơ   uw → ư   dd → đ\n'
            's sắc · f huyền · r hỏi · x ngã · j nặng · z bỏ dấu\n'
            'Ví dụ: dduwowcj → được · Vieetj → Việt · nguwowif → người\n'
            'Gõ lặp lại phím dấu để hủy (ass → as).',
            style: _p,
          ),
        ]),
        _Group(title: 'GÕ VNI', children: const [
          Text(
            '1 sắc · 2 huyền · 3 hỏi · 4 ngã · 5 nặng · 6 â ê ô · 7 ơ ư · 8 ă · 9 đ\n'
            'Ví dụ: d9uoc75 → được · Vie6t5 → Việt',
            style: _p,
          ),
        ]),
        _Group(title: 'MẸO', children: const [
          Text(
            '• Nhấn giữ một phím để chọn ký tự phụ (à, á, ả, ã, ạ, số…)\n'
            '• Chạm phím địa cầu để chuyển Tiếng Việt ⇄ English, nhấn giữ để đổi bàn phím khác\n'
            '• Vuốt xuống trên dải gợi ý để ẩn, vuốt lên trên thanh nhỏ để hiện lại\n'
            '• Vuốt ngang trên phím cách để di chuyển con trỏ',
            style: _p,
          ),
        ]),
      ];

  // ------------------------------------------------------------ tab 1

  List<Widget> _typing() => [
        _Group(title: 'NGÔN NGỮ & KIỂU GÕ', children: [
          _Seg(
            label: 'Ngôn ngữ mặc định',
            value: s.lang,
            options: const {'vi': 'Tiếng Việt', 'en': 'English'},
            onChanged: (v) => _set('lang', v, () => s.lang = v),
          ),
          _Seg(
            label: 'Kiểu gõ tiếng Việt',
            value: s.method,
            options: const {'telex': 'Telex', 'vni': 'VNI'},
            onChanged: (v) => _set('method', v, () => s.method = v),
            footer: 'VNI tự hiện hàng phím số để gõ dấu.',
          ),
          _Seg(
            label: 'Cách đặt dấu thanh',
            value: s.toneStyle,
            options: const {'old': 'Cũ: hòa, thủy', 'new': 'Mới: hoà, thuỷ'},
            onChanged: (v) => _set('toneStyle', v, () => s.toneStyle = v),
          ),
        ]),
        _Group(title: 'GỢI Ý & TỰ ĐỘNG', children: [
          _Switch(
            title: 'Gợi ý từ',
            sub: 'Hoàn thành từ, từ đã học và từ tiếp theo',
            value: s.suggest,
            onChanged: (v) => _toggle('suggest', v, () => s.suggest = v),
          ),
          _Switch(
            title: 'Gợi ý nội dung đã sao chép',
            sub: 'Hiện nội dung clipboard trên dải gợi ý khi ô nhập trống',
            value: s.clipSuggest,
            onChanged: (v) => _toggle('clipSuggest', v, () => s.clipSuggest = v),
          ),
          _Switch(
            title: 'Tự động viết hoa',
            sub: 'Đầu câu và sau dấu chấm',
            value: s.autoCap,
            onChanged: (v) => _toggle('autoCap', v, () => s.autoCap = v),
          ),
          _Switch(
            title: 'Nhấn đôi phím cách để chấm câu',
            sub: 'Hai lần chạm phím cách thành ". "',
            value: s.doubleSpace,
            onChanged: (v) => _toggle('doubleSpace', v, () => s.doubleSpace = v),
          ),
        ]),
        _Group(
          title: 'QUYỀN RIÊNG TƯ',
          children: const [
            Text(
              'Bàn phím không học từ trong ô mật khẩu hoặc khi ứng dụng yêu cầu chế độ ẩn danh. '
              'Ô mật khẩu, email, URL và số dùng bố cục thuần, không gạch chân từ đang gõ.',
              style: _p,
            ),
          ],
        ),
      ];

  // ------------------------------------------------------------ tab 2

  List<Widget> _look() {
    final dark = s.theme == 'dark' ||
        (s.theme == 'auto' && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final pal = paletteFor(dark: dark, accent: s.accent, frost: s.frost);
    final radius = s.radius == 'small' ? 9.0 : (s.radius == 'large' ? 19.0 : 13.0);
    return [
      _Group(title: 'XEM TRƯỚC', children: [_Preview(pal: pal, radius: radius)]),
      _Group(title: 'MÀU SẮC', children: [
        _Seg(
          label: 'Giao diện',
          value: s.theme,
          options: const {'auto': 'Tự động', 'dark': 'Tối', 'light': 'Sáng'},
          onChanged: (v) => _set('theme', v, () => s.theme = v),
        ),
        _Dots(
          label: 'Màu nhấn',
          value: s.accent,
          onChanged: (v) => _set('accent', v, () => s.accent = v),
        ),
        _Seg(
          label: 'Độ mờ nền',
          value: s.frost,
          options: const {'clear': 'Trong', 'normal': 'Vừa', 'frosted': 'Mờ đục'},
          onChanged: (v) => _set('frost', v, () => s.frost = v),
          footer: 'Nền mờ đục dễ đọc hơn trên hình nền sáng hoặc nhiều chi tiết.',
        ),
      ]),
      _Group(title: 'KÍCH THƯỚC & HÌNH DẠNG', children: [
        _Seg(
          label: 'Chiều cao bàn phím',
          value: s.height,
          options: const {'low': 'Thấp', 'normal': 'Vừa', 'high': 'Cao'},
          onChanged: (v) => _set('height', v, () => s.height = v),
        ),
        _Seg(
          label: 'Độ bo góc phím',
          value: s.radius,
          options: const {'small': 'Vuông', 'medium': 'Vừa', 'large': 'Tròn'},
          onChanged: (v) => _set('radius', v, () => s.radius = v),
        ),
        _Switch(
          title: 'Hàng phím số',
          value: s.numberRow,
          onChanged: (v) => _toggle('numberRow', v, () => s.numberRow = v),
        ),
      ]),
      _Group(title: 'BỐ CỤC', children: [
        _Switch(
          title: 'Dải gợi ý & công cụ',
          sub: 'Tắt để thu gọn thành thanh nhỏ, giúp bàn phím thấp hơn. Có thể vuốt xuống trên dải để ẩn.',
          value: s.strip,
          onChanged: (v) => _toggle('strip', v, () => s.strip = v),
        ),
        _Seg(
          label: 'Chế độ một tay',
          value: s.oneHand,
          options: const {'off': 'Tắt', 'left': 'Trái', 'right': 'Phải'},
          onChanged: (v) => _set('oneHand', v, () => s.oneHand = v),
        ),
      ]),
    ];
  }

  // ------------------------------------------------------------ tab 3

  List<Widget> _gestures() => [
        _Group(title: 'CỬ CHỈ VUỐT', children: [
          _Switch(
            title: 'Vuốt để gõ',
            sub: 'Lướt ngón tay qua các chữ cái để gõ cả từ, kể cả tiếng Việt',
            value: s.swipe,
            onChanged: (v) => _toggle('swipe', v, () => s.swipe = v),
          ),
          _Switch(
            title: 'Điều khiển con trỏ',
            sub: 'Vuốt ngang trên phím cách để di chuyển con trỏ. Vuốt trái trên phím xóa để xóa từng từ',
            value: s.spaceCursor,
            onChanged: (v) => _toggle('spaceCursor', v, () => s.spaceCursor = v),
          ),
        ]),
        _Group(title: 'NHẤN GIỮ', children: [
          _Seg(
            label: 'Thời gian nhấn giữ để hiện ký tự phụ',
            value: s.longPress,
            options: const {'short': 'Ngắn', 'normal': 'Vừa', 'long': 'Dài'},
            onChanged: (v) => _set('longPress', v, () => s.longPress = v),
          ),
        ]),
        _Group(title: 'PHẢN HỒI', children: [
          _Switch(
            title: 'Rung khi gõ',
            sub: 'Phụ thuộc cài đặt rung chạm của hệ thống',
            value: s.haptic,
            onChanged: (v) => _toggle('haptic', v, () => s.haptic = v),
          ),
          _Switch(
            title: 'Âm thanh phím',
            value: s.sound,
            onChanged: (v) => _toggle('sound', v, () => s.sound = v),
          ),
        ]),
      ];

  // ------------------------------------------------------------ tab 4

  void _addWord() {
    final w = _wordCtl.text.trim().toLowerCase();
    if (w.isEmpty || w.contains(RegExp(r'\s'))) {
      _snack('Nhập một từ, không có khoảng trắng');
      return;
    }
    setState(() => words[w] = (words[w] ?? 0) + 5);
    _wordCtl.clear();
    _saveWords();
  }

  void _addShortcut() {
    final k = _scKey.text.trim().toLowerCase();
    final v = _scVal.text.trim();
    if (k.isEmpty || v.isEmpty || k.contains(RegExp(r'\s'))) {
      _snack('Nhập từ viết tắt (không khoảng trắng) và nội dung');
      return;
    }
    setState(() => shortcuts[k] = v);
    _scKey.clear();
    _scVal.clear();
    _saveShortcuts();
  }

  List<Widget> _data() {
    final sorted = words.keys.toList()..sort((a, b) => words[b]!.compareTo(words[a]!));
    return [
      _Group(
        title: 'TỪ ĐIỂN CÁ NHÂN',
        footer: '${words.length} từ. Bàn phím ưu tiên các từ này trong gợi ý.',
        children: [
          Row(
            children: [
              Expanded(child: _Field(controller: _wordCtl, hint: 'Thêm từ mới', onSubmit: _addWord)),
              const SizedBox(width: 8),
              _SmallBtn('Thêm', _addWord),
            ],
          ),
          if (sorted.isNotEmpty) const SizedBox(height: 12),
          if (sorted.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in sorted.take(80))
                  _WordChip(
                    w,
                    onDelete: () {
                      setState(() => words.remove(w));
                      _saveWords();
                    },
                  ),
              ],
            ),
          if (sorted.length > 80)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Chỉ hiển thị 80 từ dùng nhiều nhất.', style: _p),
            ),
        ],
      ),
      _Group(
        title: 'PHÍM TẮT GÕ NHANH',
        footer: 'Gõ từ viết tắt rồi nhấn phím cách để thay bằng nội dung đầy đủ.',
        children: [
          Row(
            children: [
              Expanded(flex: 2, child: _Field(controller: _scKey, hint: 'Viết tắt, ví dụ sdt')),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: _Field(controller: _scVal, hint: 'Nội dung', onSubmit: _addShortcut)),
              const SizedBox(width: 8),
              _SmallBtn('Thêm', _addShortcut),
            ],
          ),
          for (final e in shortcuts.entries)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(e.key, style: _h.copyWith(fontSize: 14)),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded, color: Color(0xAAFFFFFF), size: 18),
                  ),
                  Expanded(
                    child: Text(e.value,
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 15)),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() => shortcuts.remove(e.key));
                      _saveShortcuts();
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.close_rounded, color: Color(0xCCFFFFFF), size: 20),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      _Group(title: 'QUẢN LÝ DỮ LIỆU', children: [
        _Btn('Xóa từ đã học và emoji gần đây', () {
          _confirm('Xóa dữ liệu đã học?', 'Từ điển cá nhân và emoji gần đây sẽ bị xóa. Phím tắt được giữ lại.', () {
            setState(() => words = {});
            _pref('userdict', '');
            _pref('recentEmoji', '');
            _snack('Đã xóa dữ liệu đã học');
          });
        }),
        const SizedBox(height: 10),
        _Btn('Đặt lại tất cả cài đặt', () {
          _confirm('Đặt lại cài đặt?', 'Mọi tùy chọn trở về mặc định. Từ điển và phím tắt được giữ lại.', () {
            final d = KbSettings();
            for (final e in d.toMap().entries) {
              _pref(e.key, e.value);
            }
            setState(() => s = d);
            _snack('Đã đặt lại cài đặt');
          });
        }),
      ]),
      _Group(title: 'VỀ ỨNG DỤNG', children: const [
        Text(
          'Glass Keyboard 2.0\n'
          'Bàn phím kính lỏng, gõ Telex/VNI, vuốt để gõ, gợi ý từ và emoji. '
          'Mọi dữ liệu học được chỉ lưu trên máy của bạn.',
          style: _p,
        ),
      ]),
    ];
  }
}

// ===================================================================== widgets

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children, this.footer});
  final String title;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(title, style: _label),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0x2EFFFFFF),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0x66FFFFFF)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 8),
              child: Text(footer!, style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final void Function(int) onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 66,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0x38FFFFFF),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0x77FFFFFF)),
            ),
            child: Row(
              children: [
                for (int i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                        decoration: BoxDecoration(
                          color: i == index ? const Color(0x55FFFFFF) : const Color(0x00FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_tabs[i].icon, size: 22, color: Colors.white),
                            const SizedBox(height: 2),
                            Text(
                              _tabs[i].name,
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: i == index ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.sub, required this.done, required this.onTap});
  final String n;
  final String title;
  final String sub;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x28FFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: Row(
          children: [
            Text(n, style: _h),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  Text(sub, style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
                ],
              ),
            ),
            Icon(done ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                color: done ? const Color(0xFF7CFFB2) : Colors.white),
          ],
        ),
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({required this.label, required this.value, required this.options, required this.onChanged, this.footer});
  final String label;
  final String value;
  final Map<String, String> options;
  final void Function(String) onChanged;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _p),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final e in options.entries)
                Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(e.key),
                    child: Container(
                      height: 40,
                      margin: const EdgeInsets.only(right: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: e.key == value ? const Color(0x66FFFFFF) : const Color(0x22FFFFFF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: e.key == value ? const Color(0xCCFFFFFF) : const Color(0x44FFFFFF),
                        ),
                      ),
                      child: Text(
                        e.value,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: e.key == value ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(footer!, style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.label, required this.value, required this.onChanged});
  final String label;
  final String value;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _p),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final name in accentColors.keys)
                GestureDetector(
                  onTap: () => onChanged(name),
                  child: Container(
                    width: 40,
                    height: 40,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: accentColorOf(name),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: name == value ? Colors.white : const Color(0x55FFFFFF),
                        width: name == value ? 3 : 1,
                      ),
                    ),
                    child: name == value ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.title, required this.value, required this.onChanged, this.sub});
  final String title;
  final String? sub;
  final bool value;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  if (sub != null) Text(sub!, style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 50,
              height: 30,
              padding: const EdgeInsets.all(3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? const Color(0xCC6EB4FF) : const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0x88FFFFFF)),
              ),
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x77FFFFFF)),
        ),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
      ),
    );
  }
}

class _SmallBtn extends StatelessWidget {
  const _SmallBtn(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0x66FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xAAFFFFFF)),
        ),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.controller, required this.hint, this.onSubmit});
  final TextEditingController controller;
  final String hint;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0x28FFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0x88FFFFFF), fontSize: 14),
        ),
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip(this.word, {required this.onDelete});
  final String word;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(word, style: const TextStyle(color: Colors.white, fontSize: 14)),
          GestureDetector(
            onTap: onDelete,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 16, color: Color(0xCCFFFFFF)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A miniature keyboard drawn with the real glass painters.
class _Preview extends StatelessWidget {
  const _Preview({required this.pal, required this.radius});
  final GlassPalette pal;
  final double radius;

  Widget _key(String t, {GlassKind kind = GlassKind.normal, double w = 40, IconData? icon}) {
    final color = kind == GlassKind.accent ? Colors.white : pal.text;
    return Container(
      width: w,
      height: 44,
      margin: const EdgeInsets.all(3),
      child: CustomPaint(
        painter: GlassPainter(kind: kind, pal: pal, radius: radius),
        child: Center(
          child: icon != null
              ? Icon(icon, color: color, size: 20)
              : Text(t, style: TextStyle(color: color, fontSize: 19, fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 134,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: PanelPainter(pal))),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _key('V'),
                      _key('i'),
                      _key('ệ'),
                      _key('t'),
                      _key('', kind: GlassKind.special, icon: Icons.backspace_outlined),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _key('?123', kind: GlassKind.special, w: 56),
                      _key('', kind: GlassKind.normal, w: 96, icon: Icons.space_bar_rounded),
                      _key('', kind: GlassKind.accent, w: 56, icon: Icons.keyboard_return_rounded),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
