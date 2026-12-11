package com.example.glass_keyboard

import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.inputmethodservice.InputMethodService
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import android.text.InputType
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Keyboard whose UI is a Flutter view (Dart entrypoint `imeMain`).
 * Dart does all typing logic (Telex/VNI, suggestions, swipe) and drives the
 * focused text field through the "glass_keyboard/ime" channel.
 */
class GlassKeyboardService : InputMethodService() {

    private var engine: FlutterEngine? = null
    private var flutterView: FlutterView? = null
    private var channel: MethodChannel? = null
    private var composing = false
    private var lastPayload: Map<String, Any>? = null
    private var insetL = 0
    private var insetR = 0
    private var insetB = 0
    private var heightOverridePx = -1 // exact height requested by Dart
    private var reachesBottom = false // keyboard window is drawn behind the navigation bar

    private val density get() = resources.displayMetrics.density

    override fun onCreate() {
        super.onCreate()
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(applicationContext)
        loader.ensureInitializationComplete(applicationContext, null)

        val e = FlutterEngine(this)
        e.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "imeMain")
        )
        channel = MethodChannel(e.dartExecutor.binaryMessenger, "glass_keyboard/ime").also {
            it.setMethodCallHandler(::onCall)
        }
        engine = e
    }

    override fun onCreateInputView(): View {
        val e = engine!!
        flutterView?.detachFromFlutterEngine()

        val texture = FlutterTextureView(this).apply { isOpaque = false } // keep the glass see-through
        val fv = FlutterView(this, texture)
        fv.attachToFlutterEngine(e)
        flutterView = fv
        fv.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> updateReach() }

        val frame = FrameLayout(this)
        frame.addView(fv, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, currentHeightPx()))
        // Gesture-navigation bar / 3-button bar / display cut-outs.
        frame.setOnApplyWindowInsetsListener { _, wi ->
            readInsets(wi)
            applyMetrics()
            wi
        }
        return frame
    }

    override fun onEvaluateFullscreenMode() = false

    // ------------------------------------------------------------- metrics

    @Suppress("DEPRECATION")
    private fun readInsets(wi: WindowInsets) {
        if (Build.VERSION.SDK_INT >= 30) {
            val i = wi.getInsets(WindowInsets.Type.navigationBars() or WindowInsets.Type.displayCutout())
            insetL = i.left; insetR = i.right; insetB = i.bottom
        } else {
            insetL = wi.systemWindowInsetLeft; insetR = wi.systemWindowInsetRight; insetB = wi.systemWindowInsetBottom
        }
    }

    private fun isGestureNav(): Boolean =
        try { Settings.Secure.getInt(contentResolver, "navigation_mode", 0) == 2 } catch (_: Throwable) { false }

    private fun isLandscape() = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE

    private fun isDark() =
        (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES

    private fun padLdp() = maxOf(insetL / density, if (isGestureNav()) 14f else 3f)
    private fun padRdp() = maxOf(insetR / density, if (isGestureNav()) 14f else 3f)
    private fun navBarPx(): Int {
        for (name in listOf("navigation_bar_frame_height", "navigation_bar_height")) {
            val id = resources.getIdentifier(name, "dimen", "android")
            if (id > 0) return resources.getDimensionPixelSize(id)
        }
        return (24 * density).toInt()
    }

    /**
     * Newer Android versions draw the keyboard window edge-to-edge, behind the
     * navigation bar (gesture pill, hide-keyboard chevron, IME switcher). The
     * insets are often reported as 0 for this window, so detect it directly.
     */
    private fun updateReach() {
        val fv = flutterView ?: return
        if (!fv.isAttachedToWindow || fv.height <= 0) return
        val loc = IntArray(2)
        fv.getLocationOnScreen(loc)
        val bottom = loc[1] + fv.height
        val full = if (Build.VERSION.SDK_INT >= 30)
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager).currentWindowMetrics.bounds.height()
        else resources.displayMetrics.heightPixels
        val reaches = bottom >= full - 2
        if (reaches != reachesBottom) {
            reachesBottom = reaches
            applyMetrics()
        }
    }

    private fun padBdp(): Float {
        val nav = if (reachesBottom && (!isLandscape() || isGestureNav())) navBarPx() else 0
        return 8f + maxOf(insetB, nav) / density
    }

    private fun heightPx(): Int {
        val p = Prefs.all(this)
        val rows = 4 + (if (p["numberRow"] == "true" || (p["method"] == "vni" && p["lang"] != "en")) 1 else 0)
        val scale = when (p["height"]) { "low" -> 0.88f; "high" -> 1.12f; else -> 1f }
        val tablet = resources.configuration.smallestScreenWidthDp >= 600
        var row = if (isLandscape()) 34f else 50f
        if (tablet) row += if (isLandscape()) 10f else 6f
        row *= scale
        val bar = if (p["strip"] == "false") 18f else 44f
        val dp = bar + 4f + rows * row + padBdp()
        return (dp * density).toInt()
    }

    private fun metrics(): Map<String, Any> = mapOf(
        "padL" to padLdp().toDouble(),
        "padR" to padRdp().toDouble(),
        "padB" to padBdp().toDouble(),
        "dark" to isDark(),
        "landscape" to isLandscape(),
        "gesture" to isGestureNav(),
        "tablet" to (resources.configuration.smallestScreenWidthDp >= 600),
    )

    private fun currentHeightPx() = if (heightOverridePx > 0) heightOverridePx else heightPx()

    private fun applyHeight() {
        val fv = flutterView ?: return
        val h = currentHeightPx()
        if (fv.layoutParams?.height != h) {
            fv.layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, h)
            fv.requestLayout()
        }
    }

    private fun applyMetrics() {
        applyHeight()
        channel?.invokeMethod("metrics", metrics())
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        heightOverridePx = -1 // Dart recomputes for the new orientation
        applyMetrics()
    }

    // --------------------------------------------------------------- input

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        val type = info?.inputType ?: 0
        val cls = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        val numeric = cls == InputType.TYPE_CLASS_NUMBER || cls == InputType.TYPE_CLASS_PHONE
        val password = variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD
        val plain = type == 0 || numeric || password ||
                variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                variation == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS ||
                variation == InputType.TYPE_TEXT_VARIATION_URI
        val incognito = password ||
                ((info?.imeOptions ?: 0) and EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING) != 0

        var action = (info?.imeOptions ?: 0) and EditorInfo.IME_MASK_ACTION
        if (((info?.imeOptions ?: 0) and EditorInfo.IME_FLAG_NO_ENTER_ACTION) != 0 ||
            (type and InputType.TYPE_TEXT_FLAG_MULTI_LINE) != 0) action = 0

        val caps = try { currentInputConnection?.getCursorCapsMode(type) ?: 0 } catch (_: Throwable) { 0 }
        val clip = try {
            val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val c = cm.primaryClip
            if (c != null && c.itemCount > 0) c.getItemAt(0).coerceToText(this).toString().take(500) else ""
        } catch (_: Throwable) { "" }

        composing = false
        applyMetrics()
        val payload = HashMap<String, Any>(metrics())
        payload["prefs"] = Prefs.all(this)
        payload["plain"] = plain
        payload["incognito"] = incognito
        payload["numeric"] = numeric
        payload["enterAction"] = action
        payload["capsMode"] = caps
        payload["clip"] = clip
        lastPayload = payload
        channel?.invokeMethod("startInput", payload)
    }

    override fun onUpdateSelection(
        oldSelStart: Int, oldSelEnd: Int, newSelStart: Int, newSelEnd: Int,
        candidatesStart: Int, candidatesEnd: Int
    ) {
        super.onUpdateSelection(oldSelStart, oldSelEnd, newSelStart, newSelEnd, candidatesStart, candidatesEnd)
        // The cursor moved on its own (user tapped elsewhere): drop the composing word.
        if (composing && (newSelStart != candidatesEnd || newSelEnd != candidatesEnd)) {
            currentInputConnection?.finishComposingText()
            composing = false
            channel?.invokeMethod("resetComposing", null)
        }
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        super.onFinishInputView(finishingInput)
        if (composing) currentInputConnection?.finishComposingText()
        composing = false
        channel?.invokeMethod("windowHidden", null)
    }

    override fun onWindowShown() {
        super.onWindowShown()
        engine?.lifecycleChannel?.appIsResumed()
        flutterView?.post { updateReach() }
        try {
            val w = window?.window ?: return
            w.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
            if (Build.VERSION.SDK_INT >= 31) w.setBackgroundBlurRadius(90) // real backdrop blur, best effort
        } catch (_: Throwable) {
        }
    }

    override fun onWindowHidden() {
        super.onWindowHidden()
        engine?.lifecycleChannel?.appIsPaused()
    }

    private fun key(code: Int) = sendDownUpKeyEvents(code)

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        val ic = currentInputConnection
        var ret: Any? = null
        when (call.method) {
            "text" -> { ic?.commitText(call.arguments as String, 1); composing = false }
            "compose" -> {
                val t = call.arguments as String
                ic?.setComposingText(t, 1)
                composing = t.isNotEmpty()
            }
            "commit" -> { ic?.commitText(call.arguments as String, 1); composing = false }
            "finishComposing" -> { ic?.finishComposingText(); composing = false }
            "backspace" -> {
                if (composing) { ic?.finishComposingText(); composing = false }
                if (ic?.getSelectedText(0).isNullOrEmpty()) key(KeyEvent.KEYCODE_DEL) else ic?.commitText("", 1)
            }
            "deleteBefore" -> ic?.deleteSurroundingText(call.arguments as Int, 0)
            "deleteWord" -> {
                val before = ic?.getTextBeforeCursor(64, 0)?.toString() ?: ""
                if (before.isEmpty()) key(KeyEvent.KEYCODE_DEL) else {
                    var i = before.length
                    while (i > 0 && before[i - 1].isWhitespace()) i--
                    while (i > 0 && !before[i - 1].isWhitespace()) i--
                    ic?.deleteSurroundingText(before.length - i, 0)
                }
            }
            "enter" -> if (!sendDefaultEditorAction(true)) key(KeyEvent.KEYCODE_ENTER)
            "moveCursor" -> {
                val n = call.arguments as Int
                val code = if (n < 0) KeyEvent.KEYCODE_DPAD_LEFT else KeyEvent.KEYCODE_DPAD_RIGHT
                repeat(kotlin.math.abs(n)) { key(code) }
            }
            "editAction" -> when (call.arguments as String) {
                "selectAll" -> ic?.performContextMenuAction(android.R.id.selectAll)
                "copy" -> ic?.performContextMenuAction(android.R.id.copy)
                "cut" -> ic?.performContextMenuAction(android.R.id.cut)
                "paste" -> ic?.performContextMenuAction(android.R.id.paste)
                "left" -> key(KeyEvent.KEYCODE_DPAD_LEFT)
                "right" -> key(KeyEvent.KEYCODE_DPAD_RIGHT)
                "up" -> key(KeyEvent.KEYCODE_DPAD_UP)
                "down" -> key(KeyEvent.KEYCODE_DPAD_DOWN)
                "home" -> key(KeyEvent.KEYCODE_MOVE_HOME)
                "end" -> key(KeyEvent.KEYCODE_MOVE_END)
                else -> {}
            }
            "haptic" -> flutterView?.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
            "sound" -> {
                val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                am.playSoundEffect(
                    when (call.arguments as? String) {
                        "space" -> AudioManager.FX_KEYPRESS_SPACEBAR
                        "delete" -> AudioManager.FX_KEYPRESS_DELETE
                        "return" -> AudioManager.FX_KEYPRESS_RETURN
                        else -> AudioManager.FX_KEYPRESS_STANDARD
                    }
                )
            }
            "getState" -> ret = lastPayload
            "setHeight" -> {
                heightOverridePx = ((call.arguments as Number).toDouble() * density).toInt()
                applyHeight()
            }
            "hide" -> requestHideSelf(0)
            "openSettings" -> startActivity(
                Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
            "showPicker" -> (getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager).showInputMethodPicker()
            "setPref" -> {
                val k = call.argument<String>("key")
                val v = call.argument<String>("value")
                if (k != null && v != null) Prefs.set(this, k, v)
            }
            else -> { result.notImplemented(); return }
        }
        result.success(ret)
    }

    override fun onDestroy() {
        channel?.setMethodCallHandler(null)
        flutterView?.detachFromFlutterEngine()
        engine?.destroy()
        engine = null
        super.onDestroy()
    }
}
