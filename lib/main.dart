import 'package:flutter/material.dart';

import 'keyboard.dart';
import 'setup_screen.dart';

/// Entry point of the normal app (settings screen).
void main() => runApp(const SetupApp());

/// Entry point used by the Android input-method service (the keyboard itself).
@pragma('vm:entry-point')
void imeMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KeyboardApp());
}
