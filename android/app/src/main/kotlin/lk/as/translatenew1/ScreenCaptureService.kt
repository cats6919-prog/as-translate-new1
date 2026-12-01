package lk.as.translatenew1

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.util.DisplayMetrics
import android.view.WindowManager

/**
 * Owns one user-approved MediaProjection session.
 *
 * This milestone creates and safely tears down the projection display. Frames are
 * deliberately not saved or OCR-processed here; the next milestone will add a
 * user-selected video crop and a bounded frame-to-OCR pipeline.
 */
class ScreenCaptureService : Service() {
    companion object {
        const val ACTION_START = "lk.as.translatenew1.action.START_CAPTURE"
        const val ACTION_STOP = "lk.as.translatenew1.action.STOP_CAPTURE"
        const val EXTRA_RESULT_CODE = "projection_result_code"
        const val EXTRA_RESULT_DATA = "projection_result_data"

        private const val CHANNEL_ID = "as_translate_screen_capture"
        private const val NOTIFICATION_ID = 4108
    }

    private var projection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var workerThread: HandlerThread? = null
    private var workerHandler: Handler? = null
    private var isStopping = false

    private val projectionCallback = object : MediaProjection.Callback() {
        override fun onStop() {
            stopCapture()
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopCapture()
                return START_NOT_STICKY
            }
            ACTION_START -> startCapture(intent)
            else -> stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun startCapture(intent: Intent) {
        if (projection != null) return

        val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, 0)
        val resultData = readProjectionIntent(intent)
        if (resultCode == 0 || resultData == null) {
            stopSelf()
            return
        }

        try {
            val notification = buildNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }

            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE)
                as MediaProjectionManager
            val activeProjection = manager.getMediaProjection(resultCode, resultData)
            projection = activeProjection
            activeProjection.registerCallback(projectionCallback, Handler(mainLooper))

            val metrics = getDisplayMetrics()
            val width = metrics.widthPixels.coerceAtLeast(1)
            val height = metrics.heightPixels.coerceAtLeast(1)
            val density = metrics.densityDpi.coerceAtLeast(1)

            workerThread = HandlerThread("AsTranslateFrameReader").also { it.start() }
            workerHandler = Handler(workerThread!!.looper)

            imageReader = ImageReader.newInstance(
                width,
                height,
                android.graphics.PixelFormat.RGBA_8888,
                2
            ).also { reader ->
                reader.setOnImageAvailableListener({ source ->
                    // Drain and release frames to avoid ImageReader buffer exhaustion.
                    // No frame is persisted or analyzed in this milestone.
                    val frame = source.acquireLatestImage()
                    frame?.close()
                }, workerHandler)
            }

            virtualDisplay = activeProjection.createVirtualDisplay(
                "AS_TRANSLATE_NEW1_CAPTURE",
                width,
                height,
                density,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader!!.surface,
                null,
                workerHandler
            )
        } catch (_: Exception) {
            stopCapture()
        }
    }

    @Suppress("DEPRECATION")
    private fun readProjectionIntent(intent: Intent): Intent? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
        } else {
            intent.getParcelableExtra(EXTRA_RESULT_DATA)
        }
    }

    @Suppress("DEPRECATION")
    private fun getDisplayMetrics(): DisplayMetrics {
        val metrics = DisplayMetrics()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = getSystemService(WindowManager::class.java)
                .currentWindowMetrics.bounds
            val density = resources.displayMetrics.densityDpi
            metrics.widthPixels = bounds.width()
            metrics.heightPixels = bounds.height()
            metrics.densityDpi = density
        } else {
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager)
                .defaultDisplay.getRealMetrics(metrics)
        }
        return metrics
    }

    private fun stopCapture() {
        if (isStopping) return
        isStopping = true

        try {
            virtualDisplay?.release()
            virtualDisplay = null

            imageReader?.setOnImageAvailableListener(null, null)
            imageReader?.close()
            imageReader = null

            projection?.unregisterCallback(projectionCallback)
            projection?.stop()
            projection = null
        } catch (_: Exception) {
            // Continue cleanup even if the projection was already revoked.
        }

        workerThread?.quitSafely()
        workerThread = null
        workerHandler = null

        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Screen translation capture",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Visible notification while screen capture is active"
            }
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("AS TRANSLATE NEW1")
            .setContentText("Screen capture is active. Stop it from the app.")
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setOngoing(true)
            .build()
    }

    override fun onDestroy() {
        if (!isStopping) {
            isStopping = true
            try {
                virtualDisplay?.release()
                imageReader?.close()
                projection?.unregisterCallback(projectionCallback)
                projection?.stop()
            } catch (_: Exception) {
                // Best-effort cleanup during service destruction.
            }
            workerThread?.quitSafely()
            virtualDisplay = null
            imageReader = null
            projection = null
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
