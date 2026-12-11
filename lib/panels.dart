import 'dart:async';

import 'package:flutter/material.dart';

import 'emoji_data.dart';
import 'glass.dart';

/// Small icon button used in the top bar and side strips.
class BarBtn extends StatelessWidget {
  const BarBtn({
    super.key,
    required this.icon,
    required this.pal,
    required this.onTap,
    this.label,
    this.enabled = true,
    this.width = 44,
  });

  final IconData icon;
  final GlassPalette pal;
  final VoidCallback onTap;
  final String? label;
  final bool enabled;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: width,
          child: Center(
            child: Icon(icon, size: 22, color: enabled ? pal.text : pal.sub),
          ),
        ),
      ),
    );
  }
}

/// A glass tile that can hold a label or an icon.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.pal,
    required this.onTap,
    this.label,
    this.icon,
    this.kind = GlassKind.normal,
  });

  final GlassPalette pal;
  final VoidCallback onTap;
  final String? label;
  final IconData? icon;
  final GlassKind kind;

  @override
  Widget build(BuildContext context) {
    final color = kind == GlassKind.accent ? Colors.white : pal.text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: CustomPaint(
          painter: GlassPainter(kind: kind, pal: pal),
          child: Center(
            child: icon != null
                ? Icon(icon, color: color, size: 22)
                : Text(
                    label ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.none,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Glass button that fires once on press and repeats while held (arrows, delete word).
class RepeatGlassButton extends StatefulWidget {
  const RepeatGlassButton({super.key, required this.pal, required this.onTick, this.icon, this.label});

  final GlassPalette pal;
  final VoidCallback onTick;
  final IconData? icon;
  final String? label;

  @override
  State<RepeatGlassButton> createState() => _RepeatGlassButtonState();
}

class _RepeatGlassButtonState extends State<RepeatGlassButton> {
  Timer? _delay;
  Timer? _rep;
  bool _down = false;

  void _start() {
    widget.onTick();
    _delay = Timer(const Duration(milliseconds: 400), () {
      _rep = Timer.periodic(const Duration(milliseconds: 70), (_) => widget.onTick());
    });
    setState(() => _down = true);
  }

  void _stop() {
    _delay?.cancel();
    _rep?.cancel();
    if (mounted) setState(() => _down = false);
  }

  @override
  void dispose() {
    _delay?.cancel();
    _rep?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.pal;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _start(),
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: CustomPaint(
          painter: GlassPainter(kind: GlassKind.normal, pal: pal, pressed: _down),
          child: Center(
            child: widget.icon != null
                ? Icon(widget.icon, color: pal.text, size: 22)
                : Text(
                    widget.label ?? '',
                    style: TextStyle(
                      color: pal.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.none,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Emoji picker with categories and a "recent" tab.
class EmojiPanel extends StatefulWidget {
  const EmojiPanel({
    super.key,
    required this.pal,
    required this.recent,
    required this.onPick,
    required this.onBack,
    required this.onDelete,
  });

  final GlassPalette pal;
  final List<String> recent;
  final void Function(String) onPick;
  final VoidCallback onBack;
  final VoidCallback onDelete;

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  int _cat = 0; // 0 = recent

  List<String> get _items {
    if (_cat == 0) return widget.recent;
    return emojiCategories[_cat - 1].items;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.pal;
    final items = _items;
    return Column(
      children: [
        SizedBox(
          height: 38,
          child: Row(
            children: [
              for (int i = 0; i <= emojiCategories.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _cat = i),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: i == _cat ? pal.text : const Color(0x00000000),
                            width: 2,
                          ),
                        ),
                      ),
                      child: i == 0
                          ? Icon(Icons.access_time_rounded, size: 20, color: pal.text)
                          : Text(emojiCategories[i - 1].icon,
                              style: const TextStyle(fontSize: 19, decoration: TextDecoration.none)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text('Chưa có emoji gần đây',
                      style: TextStyle(color: pal.sub, fontSize: 14, decoration: TextDecoration.none)),
                )
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 46,
                    mainAxisExtent: 44,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onPick(items[i]),
                    child: Center(
                      child: Text(items[i],
                          style: const TextStyle(fontSize: 26, decoration: TextDecoration.none)),
                    ),
                  ),
                ),
        ),
        SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: GlassButton(pal: pal, label: 'ABC', kind: GlassKind.special, onTap: widget.onBack),
              ),
              const Spacer(),
              SizedBox(
                width: 84,
                child: GlassButton(
                    pal: pal, icon: Icons.backspace_outlined, kind: GlassKind.special, onTap: widget.onDelete),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Text editing helpers: select all / cut / copy / paste / cursor keys.
class EditPanel extends StatelessWidget {
  const EditPanel({super.key, required this.pal, required this.onAction, required this.onBack});

  final GlassPalette pal;
  final void Function(String) onAction;
  final VoidCallback onBack;

  Widget _row(List<Widget> kids) => Expanded(child: Row(children: [for (final k in kids) Expanded(child: k)]));

  @override
  Widget build(BuildContext context) {
    GlassButton b(String label, String action, {IconData? icon}) =>
        GlassButton(pal: pal, label: label, icon: icon, onTap: () => onAction(action));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(
        children: [
          _row([
            b('Chọn tất cả', 'selectAll'),
            b('Cắt', 'cut'),
            b('Sao chép', 'copy'),
            b('Dán', 'paste'),
          ]),
          _row([
            RepeatGlassButton(pal: pal, icon: Icons.arrow_back_rounded, onTick: () => onAction('left')),
            RepeatGlassButton(pal: pal, icon: Icons.arrow_upward_rounded, onTick: () => onAction('up')),
            RepeatGlassButton(pal: pal, icon: Icons.arrow_downward_rounded, onTick: () => onAction('down')),
            RepeatGlassButton(pal: pal, icon: Icons.arrow_forward_rounded, onTick: () => onAction('right')),
          ]),
          _row([
            b('Đầu dòng', 'home'),
            b('Cuối dòng', 'end'),
            RepeatGlassButton(pal: pal, label: 'Xóa từ', onTick: () => onAction('deleteWord')),
            GlassButton(pal: pal, label: 'ABC', kind: GlassKind.accent, onTap: onBack),
          ]),
        ],
      ),
    );
  }
}
