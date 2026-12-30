package com.example.deer_bookclub_app

import android.app.UiModeManager
import android.content.Context
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Until the first page is drawn, show the colour picked in the app
        // (AppTheme saves it), which can differ from the phone's own mode.
        val mode = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.app_theme_mode", null)
        when (mode) {
            "dark" -> window.setBackgroundDrawable(ColorDrawable(Color.parseColor("#272727")))
            "light" -> window.setBackgroundDrawable(ColorDrawable(Color.WHITE))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "deer_bookclub_app/theme")
            .setMethodCallHandler { call, result ->
                if (call.method != "setMode") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                // Android 12 and up remembers this and uses it for the launch screen
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    getSystemService(UiModeManager::class.java).setApplicationNightMode(
                        when (call.arguments as? String) {
                            "dark" -> UiModeManager.MODE_NIGHT_YES
                            "light" -> UiModeManager.MODE_NIGHT_NO
                            else -> UiModeManager.MODE_NIGHT_AUTO // follow the phone
                        }
                    )
                }
                result.success(null)
            }
    }
}
