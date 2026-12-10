import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';

const _setup = MethodChannel('glass_keyboard/setup');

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

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Glass Keyboard',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                const Text(
                  'A liquid-glass keyboard. Enable it, select it, then type below.',
                  style: TextStyle(fontSize: 16, color: Color(0xD2FFFFFF)),
                ),
                const SizedBox(height: 28),
                _GlassButton('1   Enable keyboard', () => _setup.invokeMethod('openSettings')),
                const SizedBox(height: 12),
                _GlassButton('2   Switch to Glass Keyboard', () => _setup.invokeMethod('showPicker')),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0x32FFFFFF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x82FFFFFF)),
                  ),
                  child: const TextField(
                    minLines: 4,
                    maxLines: 6,
                    style: TextStyle(color: Colors.white, fontSize: 18),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Try typing here…',
                      hintStyle: TextStyle(color: Color(0x96FFFFFF)),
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

class _GlassButton extends StatelessWidget {
  const _GlassButton(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: CustomPaint(
          painter: const GlassPainter(kind: GlassKind.normal, radius: 18),
          child: Center(
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ),
      ),
    );
  }
}
