import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
const TextStyle _p = TextStyle(color: Color(0xCCFFFFFF), fontSize: 14);

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> with WidgetsBindingObserver {
  KbSettings s = KbSettings();
  bool enabled = false;
  bool selected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
      });
    } catch (_) {}
  }

  void _set(String k, String v, VoidCallback apply) {
    setState(apply);
    _setup.invokeMethod<void>('setPref', {'key': k, 'value': v});
  }

  void _toggle(String k, bool v, VoidCallback apply) => _set(k, '$v', apply);

  @override
  Widget build(BuildContext context) {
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
            children: [
              const Text('Glass Keyboard',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              const Text('Bàn phím kính lỏng cho tiếng Việt', style: _p),
              const SizedBox(height: 18),
              _Card(children: [
                const Text('Bắt đầu', style: _h),
                const SizedBox(height: 10),
                _Step(
                  n: '1',
                  title: 'Bật bàn phím',
                  done: enabled,
                  onTap: () => _setup.invokeMethod<void>('openSettings'),
                ),
                _Step(
                  n: '2',
                  title: 'Chọn làm bàn phím đang dùng',
                  done: selected,
                  onTap: () => _setup.invokeMethod<void>('showPicker'),
                ),
              ]),
              _Card(children: [
                const Text('Ngôn ngữ & kiểu gõ', style: _h),
                const SizedBox(height: 10),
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
                ),
                _Seg(
                  label: 'Cách đặt dấu',
                  value: s.toneStyle,
                  options: const {'old': 'Cũ: hòa, thủy', 'new': 'Mới: hoà, thuỷ'},
                  onChanged: (v) => _set('toneStyle', v, () => s.toneStyle = v),
                ),
              ]),
              _Card(children: [
                const Text('Hiển thị', style: _h),
                const SizedBox(height: 10),
                _Seg(
                  label: 'Giao diện',
                  value: s.theme,
                  options: const {'auto': 'Tự động', 'dark': 'Tối', 'light': 'Sáng'},
                  onChanged: (v) => _set('theme', v, () => s.theme = v),
                ),
                _Seg(
                  label: 'Chiều cao bàn phím',
                  value: s.height,
                  options: const {'low': 'Thấp', 'normal': 'Vừa', 'high': 'Cao'},
                  onChanged: (v) => _set('height', v, () => s.height = v),
                ),
                _Seg(
                  label: 'Chế độ một tay',
                  value: s.oneHand,
                  options: const {'off': 'Tắt', 'left': 'Trái', 'right': 'Phải'},
                  onChanged: (v) => _set('oneHand', v, () => s.oneHand = v),
                ),
                _Switch(
                  title: 'Hàng phím số',
                  value: s.numberRow,
                  onChanged: (v) => _toggle('numberRow', v, () => s.numberRow = v),
                ),
              ]),
              _Card(children: [
                const Text('Gõ & cử chỉ', style: _h),
                const SizedBox(height: 6),
                _Switch(
                  title: 'Vuốt để gõ',
                  sub: 'Lướt ngón tay qua các chữ cái để gõ cả từ',
                  value: s.swipe,
                  onChanged: (v) => _toggle('swipe', v, () => s.swipe = v),
                ),
                _Switch(
                  title: 'Vuốt phím cách để di chuyển con trỏ',
                  sub: 'Vuốt trái/phải trên phím cách. Vuốt trái trên phím xóa để xóa từng từ',
                  value: s.spaceCursor,
                  onChanged: (v) => _toggle('spaceCursor', v, () => s.spaceCursor = v),
                ),
                _Switch(
                  title: 'Gợi ý từ',
                  value: s.suggest,
                  onChanged: (v) => _toggle('suggest', v, () => s.suggest = v),
                ),
                _Switch(
                  title: 'Tự động viết hoa',
                  value: s.autoCap,
                  onChanged: (v) => _toggle('autoCap', v, () => s.autoCap = v),
                ),
                _Switch(
                  title: 'Nhấn đôi phím cách để chấm câu',
                  value: s.doubleSpace,
                  onChanged: (v) => _toggle('doubleSpace', v, () => s.doubleSpace = v),
                ),
                _Switch(
                  title: 'Rung khi gõ',
                  value: s.haptic,
                  onChanged: (v) => _toggle('haptic', v, () => s.haptic = v),
                ),
                _Switch(
                  title: 'Âm thanh phím',
                  value: s.sound,
                  onChanged: (v) => _toggle('sound', v, () => s.sound = v),
                ),
              ]),
              _Card(children: [
                const Text('Thử gõ', style: _h),
                const SizedBox(height: 10),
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
              _Card(children: [
                const Text('Gõ Telex nhanh', style: _h),
                const SizedBox(height: 8),
                const Text(
                  'aa → â   aw → ă   ee → ê   oo → ô   ow → ơ   uw → ư   dd → đ\n'
                  's → sắc   f → huyền   r → hỏi   x → ngã   j → nặng   z → bỏ dấu\n'
                  'Ví dụ: dduwowcj → được,  Vieetj → Việt,  nguwowif → người\n'
                  'Gõ lặp lại phím dấu để hủy (ass → as).',
                  style: _p,
                ),
                const SizedBox(height: 12),
                const Text('Gõ VNI', style: _h),
                const SizedBox(height: 8),
                const Text(
                  '1 sắc   2 huyền   3 hỏi   4 ngã   5 nặng   6 â ê ô   7 ơ ư   8 ă   9 đ\n'
                  'Ví dụ: d9uoc75 → được,  Vie6t5 → Việt',
                  style: _p,
                ),
                const SizedBox(height: 12),
                const Text('Mẹo', style: _h),
                const SizedBox(height: 8),
                const Text(
                  '• Nhấn giữ một phím để chọn ký tự phụ (à, á, ả, ã, ạ, số…)\n'
                  '• Nhấn giữ phím địa cầu để đổi bàn phím khác\n'
                  '• Nhấn phím địa cầu để chuyển Tiếng Việt ⇄ English',
                  style: _p,
                ),
              ]),
              _Card(children: [
                const Text('Dữ liệu', style: _h),
                const SizedBox(height: 8),
                _Btn(
                  'Xóa các từ đã học',
                  () {
                    _setup.invokeMethod<void>('setPref', {'key': 'userdict', 'value': ''});
                    _setup.invokeMethod<void>('setPref', {'key': 'recentEmoji', 'value': ''});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã xóa dữ liệu đã học')),
                    );
                  },
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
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
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.done, required this.onTap});
  final String n;
  final String title;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 52,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0x28FFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: Row(
          children: [
            Text(n, style: _h),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16))),
            Icon(done ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                color: done ? const Color(0xFF7CFFB2) : Colors.white),
          ],
        ),
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({required this.label, required this.value, required this.options, required this.onChanged});
  final String label;
  final String value;
  final Map<String, String> options;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
