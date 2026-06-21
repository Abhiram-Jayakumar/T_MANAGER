package com.tmanager.t_manager

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Enforces Deep Work app blocking, the same way system "Focus mode" feels: the
 * instant a blocked app comes to the foreground we bounce the user back to the
 * home screen (and, if permitted, cover it with a focus overlay), so the app
 * effectively won't open until the session ends.
 *
 * The active session (which packages, until when) is shared from Flutter via
 * [SharedPreferences] written in [MainActivity]. Reading it on each event keeps
 * the service stateless and always current.
 */
class FocusAccessibilityService : AccessibilityService() {

    companion object {
        const val PREFS = "focus_blocker"
        const val KEY_ACTIVE = "active"
        const val KEY_PACKAGES = "packages"
        const val KEY_END_TIME = "endTime"
        private const val TAG = "AppBlocker"
    }

    private val handler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        // Ignore our own UI and the system UI / launcher chrome.
        if (pkg == packageName) {
            removeOverlay()
            return
        }

        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ACTIVE, false)) {
            removeOverlay()
            return
        }
        // Session finished? Clear and stop blocking.
        val end = prefs.getLong(KEY_END_TIME, 0L)
        if (end in 1..System.currentTimeMillis()) {
            prefs.edit().putBoolean(KEY_ACTIVE, false).apply()
            removeOverlay()
            return
        }

        val blocked = prefs.getStringSet(KEY_PACKAGES, emptySet()) ?: emptySet()
        if (blocked.contains(pkg)) {
            Log.d(TAG, "blocked app opened: $pkg -> bouncing out")
            // Kick the user out immediately, then optionally cover with overlay.
            performGlobalAction(GLOBAL_ACTION_HOME)
            showOverlay(appLabel(pkg))
        } else {
            removeOverlay()
        }
    }

    override fun onInterrupt() {}

    // ---- Block overlay --------------------------------------------------------
    private fun showOverlay(blockedName: String?) {
        if (!Settings.canDrawOverlays(this)) {
            // No overlay permission: the GLOBAL_ACTION_HOME above still blocks.
            return
        }
        // Rebuild so the message matches the most recent blocked app.
        removeOverlay()
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE,
        )
        overlayView = buildOverlayView(blockedName)
        try {
            wm.addView(overlayView, params)
        } catch (e: Exception) {
            Log.e(TAG, "addView failed", e)
            overlayView = null
        }
    }

    private fun buildOverlayView(blockedName: String?): View {
        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.parseColor("#1B1623"))
            isClickable = true
        }
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(64, 0, 64, 0)
        }
        val title = TextView(this).apply {
            text = "Stay focused"
            setTextColor(Color.WHITE)
            textSize = 28f
            gravity = Gravity.CENTER
        }
        val subtitle = TextView(this).apply {
            text = (blockedName ?: "This app") +
                " is blocked during your Deep Work session."
            setTextColor(Color.parseColor("#C9B8FF"))
            textSize = 16f
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 48)
        }
        val backButton = Button(this).apply {
            text = "Back to focus"
            setOnClickListener { returnToApp() }
        }
        column.addView(title)
        column.addView(subtitle)
        column.addView(backButton)
        root.addView(
            column,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ).apply { gravity = Gravity.CENTER },
        )
        return root
    }

    private fun returnToApp() {
        removeOverlay()
        val launch = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        }
        if (launch != null) startActivity(launch)
    }

    private fun removeOverlay() {
        val view = overlayView ?: return
        try {
            windowManager?.removeView(view)
        } catch (_: Exception) {
            // Already detached.
        }
        overlayView = null
    }

    private fun appLabel(pkg: String): String? = try {
        val info = packageManager.getApplicationInfo(pkg, 0)
        packageManager.getApplicationLabel(info).toString()
    } catch (_: Exception) {
        null
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        removeOverlay()
        super.onDestroy()
    }
}
