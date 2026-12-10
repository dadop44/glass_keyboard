# Glass Keyboard (Flutter)

Liquid-glass Android keyboard. The keyboard UI is Flutter (`lib/keyboard.dart`);
a small Kotlin `InputMethodService` hosts it and types into the focused field.

## Get the APK

**Option A – GitHub (no local setup):**
push this folder to a GitHub repo (branch `main`) → *Actions* tab → *Build APK* → download
the `GlassKeyboard-apk` artifact (contains `GlassKeyboard.apk`).

**Option B – your computer:** install Flutter + Android Studio (SDK) + JDK 17, then:

    bash tool/build_apk.sh        # -> dist/GlassKeyboard.apk

## Install
Copy the APK to the phone and open it (allow "install unknown apps"), then open
*Glass Keyboard* → **1 Enable keyboard** → **2 Switch to Glass Keyboard**.
