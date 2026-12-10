package com.example.glass_keyboard

import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glass_keyboard/setup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openSettings" -> {
                        startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                        result.success(null)
                    }
                    "showPicker" -> {
                        (getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager)
                            .showInputMethodPicker()
                        result.success(null)
                    }
                    "getPrefs" -> result.success(Prefs.all(this))
                    "setPref" -> {
                        val k = call.argument<String>("key")
                        val v = call.argument<String>("value")
                        if (k != null && v != null) Prefs.set(this, k, v)
                        result.success(null)
                    }
                    "status" -> {
                        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                        val enabled = imm.enabledInputMethodList.any { it.packageName == packageName }
                        val cur = Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD) ?: ""
                        result.success(mapOf("enabled" to enabled, "selected" to cur.startsWith("$packageName/")))
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
