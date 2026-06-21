package com.tmanager.t_manager

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "com.tmanager.t_manager/app_blocker"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Let the full-screen alarm notification wake the screen and show over
        // the lock screen when a task's due time arrives.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" -> result.success(isAccessibilityEnabled())
                    "openAccessibilitySettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        result.success(null)
                    }
                    "hasOverlayPermission" -> result.success(Settings.canDrawOverlays(this))
                    "openOverlaySettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName"),
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        result.success(null)
                    }
                    "startBlocking" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        val endTime = (call.argument<Number>("endTime"))?.toLong() ?: 0L
                        writeSession(packages, endTime, active = true)
                        result.success(null)
                    }
                    "stopBlocking" -> {
                        writeSession(emptyList(), 0L, active = false)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Persists the active session so the accessibility service can read it. */
    private fun writeSession(packages: List<String>, endTime: Long, active: Boolean) {
        getSharedPreferences(FocusAccessibilityService.PREFS, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(FocusAccessibilityService.KEY_ACTIVE, active)
            .putStringSet(FocusAccessibilityService.KEY_PACKAGES, packages.toSet())
            .putLong(FocusAccessibilityService.KEY_END_TIME, endTime)
            .apply()
    }

    /** Whether our accessibility service is enabled in system settings. */
    private fun isAccessibilityEnabled(): Boolean {
        val expected = "$packageName/$packageName.FocusAccessibilityService"
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabled)
        while (splitter.hasNext()) {
            val component = splitter.next()
            if (component.equals(expected, ignoreCase = true)) return true
        }
        return false
    }
}
