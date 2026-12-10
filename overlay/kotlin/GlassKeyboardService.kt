package com.example.glass_keyboard

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.text.InputType
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.FrameLayout
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Android keyboard whose UI is a Flutter view (Dart entrypoint `imeMain`).
 * Dart sends key events over the "glass_keyboard/ime" channel; this service
 * forwards them to the focused text field.
 */
class GlassKeyboardService : InputMethodService() {

    private var engine: FlutterEngine? = null
    private var flutterView: FlutterView? = null
    private var channel: MethodChannel? = null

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

        val texture = FlutterTextureView(this).apply { isOpaque = false } // keep glass see-through
        val fv = FlutterView(this, texture)
        fv.attachToFlutterEngine(e)
        flutterView = fv

        val height = (262 * resources.displayMetrics.density).toInt()
        return FrameLayout(this).apply {
            addView(fv, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, height))
        }
    }

    override fun onEvaluateFullscreenMode() = false

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        val type = info?.inputType ?: 0
        val cls = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        val numeric = cls == InputType.TYPE_CLASS_NUMBER || cls == InputType.TYPE_CLASS_PHONE
        val noCaps = variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                variation == InputType.TYPE_TEXT_VARIATION_URI
        channel?.invokeMethod(
            "startInput",
            mapOf("symbols" to numeric, "shift" to (cls == InputType.TYPE_CLASS_TEXT && !noCaps))
        )
    }

    override fun onWindowShown() {
        super.onWindowShown()
        engine?.lifecycleChannel?.appIsResumed()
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

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        val ic = currentInputConnection
        when (call.method) {
            "text" -> ic?.commitText(call.arguments as String, 1)
            "backspace" -> {
                if (ic?.getSelectedText(0).isNullOrEmpty()) sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)
                else ic?.commitText("", 1)
            }
            "enter" -> if (!sendDefaultEditorAction(true)) sendDownUpKeyEvents(KeyEvent.KEYCODE_ENTER)
            "haptic" -> flutterView?.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
            else -> {
                result.notImplemented()
                return
            }
        }
        result.success(null)
    }

    override fun onDestroy() {
        channel?.setMethodCallHandler(null)
        flutterView?.detachFromFlutterEngine()
        engine?.destroy()
        engine = null
        super.onDestroy()
    }
}
