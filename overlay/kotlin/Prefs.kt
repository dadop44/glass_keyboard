package com.example.glass_keyboard

import android.content.Context

/** String preferences shared by the settings app and the keyboard service. */
object Prefs {
    private fun sp(c: Context) = c.getSharedPreferences("glass_kb", Context.MODE_PRIVATE)

    fun all(c: Context): Map<String, String> = sp(c).all.mapValues { it.value.toString() }

    fun set(c: Context, key: String, value: String) {
        sp(c).edit().putString(key, value).apply()
    }

    fun get(c: Context, key: String, def: String): String = sp(c).getString(key, def) ?: def
}
