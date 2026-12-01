package lk.`as`.translatenew1

import android.app.Service
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.pm.ServiceInfo
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView

/**
 * User-controlled floating Sinhala subtitle window.
 * Android requires the user to grant "Display over other apps" access.
 */
class SubtitleOverlayService : Service() {
    companion object {
        const val ACTION_SHOW = "lk.as.translatenew1.overlay.SHOW"
        const val ACTION_UPDATE = "lk.as.translatenew1.overlay.UPDATE"
        const val ACTION_HIDE = "lk.as.translatenew1.overlay.HIDE"
        const val EXTRA_TEXT = "subtitle_text"
        private const val CHANNEL_ID = "as_translate_subtitle_overlay"
        private const val NOTIFICATION_ID = 4202
    }

    private var windowManager: WindowManager? = null
    private var subtitleView: TextView? = null
    private var layoutParams: WindowManager.LayoutParams? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_HIDE) {
            hideSubtitle()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }
        startOverlayForegroundNotification()
        when (intent?.action) {
            ACTION_SHOW -> showSubtitle(intent.getStringExtra(EXTRA_TEXT).orEmpty())
            ACTION_UPDATE -> updateSubtitle(intent.getStringExtra(EXTRA_TEXT).orEmpty())
        }
        return START_NOT_STICKY
    }

    private fun startOverlayForegroundNotification() {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Floating subtitle overlay",
                    NotificationManager.IMPORTANCE_LOW
                ).apply { description = "Shows when Sinhala subtitles float above other apps." }
            )
        }
        val notification = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }.setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("AS TRANSLATE NEW1")
            .setContentText("Floating Sinhala subtitles are active")
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun showSubtitle(text: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !android.provider.Settings.canDrawOverlays(this)) {
            stopSelf()
            return
        }
        if (subtitleView != null) {
            updateSubtitle(text)
            return
        }

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        val background = GradientDrawable().apply {
            setColor(0xDD101010.toInt())
            cornerRadius = 22f
            setStroke(2, 0x6633CC88)
        }
        val view = TextView(this).apply {
            this.text = text
            setTextColor(Color.WHITE)
            textSize = 19f
            gravity = Gravity.CENTER
            setPadding(24, 14, 24, 14)
            this.background = background
            maxLines = 4
            elevation = 8f
        }
        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            windowType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
            x = 0
            y = 110
            width = (resources.displayMetrics.widthPixels * 0.92f).toInt()
        }

        try {
            windowManager?.addView(view, params)
            subtitleView = view
            layoutParams = params
        } catch (_: Exception) {
            subtitleView = null
            layoutParams = null
            stopForegroundCompat()
            stopSelf()
        }
    }

    private fun updateSubtitle(text: String) {
        if (text.isBlank()) return
        val view = subtitleView
        if (view == null) {
            showSubtitle(text)
        } else {
            view.post { view.text = text }
        }
    }

    private fun hideSubtitle() {
        val view = subtitleView
        if (view != null) {
            try {
                windowManager?.removeView(view)
            } catch (_: Exception) {
                // The system may already have removed the window.
            }
        }
        subtitleView = null
        layoutParams = null
    }

    override fun onDestroy() {
        hideSubtitle()
        windowManager = null
        stopForegroundCompat()
        super.onDestroy()
    }
}
