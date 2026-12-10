#!/usr/bin/env bash
# Builds dist/GlassKeyboard.apk. Needs: Flutter (stable), JDK 17, Android SDK.
set -euo pipefail
cd "$(dirname "$0")/.."

# 1) Generate the standard Android scaffolding, keeping our own Dart code + pubspec.
if [ ! -d android ]; then
  tmp="$(mktemp -d)"
  cp -r lib "$tmp/lib" && cp pubspec.yaml "$tmp/pubspec.yaml"
  flutter create --platforms=android --org com.example --project-name glass_keyboard .
  rm -rf lib && cp -r "$tmp/lib" lib && cp "$tmp/pubspec.yaml" pubspec.yaml
  rm -rf test analysis_options.yaml
fi

# 2) Add the native keyboard service on top.
pkg=android/app/src/main/kotlin/com/example/glass_keyboard
mkdir -p "$pkg" android/app/src/main/res/xml
cp overlay/kotlin/*.kt "$pkg/"
cp overlay/res/xml/method.xml android/app/src/main/res/xml/
python3 tool/patch_manifest.py

# 3) Build.
flutter pub get
flutter build apk --release

mkdir -p dist
cp build/app/outputs/flutter-apk/app-release.apk dist/GlassKeyboard.apk
echo "APK ready: dist/GlassKeyboard.apk"
