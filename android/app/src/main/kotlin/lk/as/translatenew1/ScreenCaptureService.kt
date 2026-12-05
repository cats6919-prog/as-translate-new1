package lk.`as`.translatenew1

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.Rect
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.util.DisplayMetrics
import android.view.WindowManager
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.util.concurrent.atomic.AtomicBoolean

/**
 * User-approved screen capture. Only the explicitly selected video rectangle
 * is converted to a bitmap and passed to on-device OCR. Full-screen OCR is
 * never used. Raw frames are closed immediately and are not persisted.
 */
class ScreenCaptureService : Service() {
    companion object {
        const val ACTION_START = "lk.as.translatenew1.action.START_CAPTURE"
        const val ACTION_STOP = "lk.as.translatenew1.action.STOP_CAPTURE"
        const val ACTION_PAUSE = "lk.as.translatenew1.action.PAUSE_CAPTURE"
        const val ACTION_RESUME = "lk.as.translatenew1.action.RESUME_CAPTURE"
        const val EXTRA_RESULT_CODE = "projection_result_code"
        const val EXTRA_RESULT_DATA = "projection_result_data"
        const val EXTRA_REGION_LEFT = "region_left"
        const val EXTRA_REGION_TOP = "region_top"
        const val EXTRA_REGION_WIDTH = "region_width"
        const val EXTRA_REGION_HEIGHT = "region_height"
        const val EXTRA_AUTO_DETECT = "auto_detect_subtitle_region"
        private const val CHANNEL_ID = "as_translate_screen_capture"
        private const val NOTIFICATION_ID = 4108
        private const val OCR_INTERVAL_MS = 850L
    }

    private var projection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var workerThread: HandlerThread? = null
    private var workerHandler: Handler? = null
    private var recognizer: TextRecognizer? = null
    private val isRecognizing = AtomicBoolean(false)
    private var lastOcrAt = 0L
    private var regionLeft = 0.0
    private var regionTop = 0.0
    private var regionWidth = 0.0
    private var regionHeight = 0.0
    private var autoDetectRegion = false
    private var autoDetectionFinished = false
    private var captureWidth = 0
    private var captureHeight = 0
    private var captureDensity = 0
    private var isStopping = false
    @Volatile private var isPaused = false

    private val projectionCallback = object : MediaProjection.Callback() {
        override fun onStop() { stopCapture() }
    }

    private val displayListener = object : DisplayManager.DisplayListener {
        override fun onDisplayAdded(displayId: Int) = Unit
        override fun onDisplayRemoved(displayId: Int) = Unit
        override fun onDisplayChanged(displayId: Int) {
            if (displayId != android.view.Display.DEFAULT_DISPLAY || isStopping) return
            val metrics = getDisplayMetrics()
            val width = metrics.widthPixels.coerceAtLeast(1)
            val height = metrics.heightPixels.coerceAtLeast(1)
            val density = metrics.densityDpi.coerceAtLeast(1)
            if (width == captureWidth && height == captureHeight && density == captureDensity) return
            workerHandler?.post { resizeCaptureSurface(width, height, density) }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> { stopCapture(); return START_NOT_STICKY }
            ACTION_PAUSE -> { isPaused = true }
            ACTION_RESUME -> { isPaused = false }
            ACTION_START -> startCapture(intent)
            else -> stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun startCapture(intent: Intent) {
        if (projection != null) return
        val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, 0)
        val resultData = readProjectionIntent(intent)
        regionLeft = intent.getDoubleExtra(EXTRA_REGION_LEFT, -1.0)
        regionTop = intent.getDoubleExtra(EXTRA_REGION_TOP, -1.0)
        regionWidth = intent.getDoubleExtra(EXTRA_REGION_WIDTH, -1.0)
        regionHeight = intent.getDoubleExtra(EXTRA_REGION_HEIGHT, -1.0)
        autoDetectRegion = intent.getBooleanExtra(EXTRA_AUTO_DETECT, false)
        autoDetectionFinished = !autoDetectRegion
        if (resultCode == 0 || resultData == null || !validRegion()) {
            stopSelf()
            return
        }

        try {
            val notification = buildNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
            } else startForeground(NOTIFICATION_ID, notification)

            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val activeProjection = manager.getMediaProjection(resultCode, resultData)
                ?: throw IllegalStateException("MediaProjection permission could not be initialized.")
            projection = activeProjection
            activeProjection.registerCallback(projectionCallback, Handler(mainLooper))

            recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            val metrics = getDisplayMetrics()
            val frameWidth = metrics.widthPixels.coerceAtLeast(1)
            val frameHeight = metrics.heightPixels.coerceAtLeast(1)
            val density = metrics.densityDpi.coerceAtLeast(1)

            workerThread = HandlerThread("AsTranslateFrameReader").also { it.start() }
            workerHandler = Handler(workerThread!!.looper)
            captureWidth = frameWidth
            captureHeight = frameHeight
            captureDensity = density
            imageReader = createImageReader(frameWidth, frameHeight)
            virtualDisplay = activeProjection.createVirtualDisplay(
                "AS_TRANSLATE_NEW1_CAPTURE", frameWidth, frameHeight, density,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader!!.surface, null, workerHandler)
            (getSystemService(Context.DISPLAY_SERVICE) as DisplayManager)
                .registerDisplayListener(displayListener, Handler(mainLooper))
        } catch (error: Exception) {
            CaptionEventBridge.emitError(error.message ?: "Screen capture could not start.")
            stopCapture()
        }
    }

    private fun createImageReader(width: Int, height: Int): ImageReader {
        return ImageReader.newInstance(width, height, android.graphics.PixelFormat.RGBA_8888, 2).also { reader ->
            reader.setOnImageAvailableListener({ source ->
                val frame = source.acquireLatestImage() ?: return@setOnImageAvailableListener
                try {
                    val now = android.os.SystemClock.elapsedRealtime()
                    if (!isPaused && now - lastOcrAt >= OCR_INTERVAL_MS && isRecognizing.compareAndSet(false, true)) {
                        lastOcrAt = now
                        if (autoDetectRegion && !autoDetectionFinished) detectSubtitleRegion(frame)
                        else recognizeSelectedRegion(frame)
                    }
                } catch (error: Exception) {
                    isRecognizing.set(false)
                    CaptionEventBridge.emitError(error.message ?: "Unable to read captured frame.")
                } finally {
                    frame.close()
                }
            }, workerHandler)
        }
    }

    private fun resizeCaptureSurface(width: Int, height: Int, density: Int) {
        if (isStopping || virtualDisplay == null || projection == null) return
        if (width == captureWidth && height == captureHeight && density == captureDensity) return
        try {
            val replacement = createImageReader(width, height)
            val previous = imageReader
            virtualDisplay?.resize(width, height, density)
            virtualDisplay?.setSurface(replacement.surface)
            imageReader = replacement
            captureWidth = width
            captureHeight = height
            captureDensity = density
            previous?.setOnImageAvailableListener(null, null)
            previous?.close()
            lastOcrAt = 0L
        } catch (error: Exception) {
            CaptionEventBridge.emitError(error.message ?: "Unable to adjust capture after screen rotation.")
        }
    }

    private fun validRegion(): Boolean =
        regionLeft.isFinite() && regionTop.isFinite() &&
        regionWidth.isFinite() && regionHeight.isFinite() &&
        regionLeft >= 0 && regionTop >= 0 &&
        regionWidth > 0 && regionHeight > 0 &&
        regionLeft + regionWidth <= 1 && regionTop + regionHeight <= 1


    /**
     * Auto mode examines only the lower 70% of the user-approved screen capture.
     * ML Kit runs locally; frames are never stored or uploaded. The detected
     * subtitle line is expanded into a practical crop for subsequent OCR.
     */
    private fun detectSubtitleRegion(frame: Image) {
        val bitmap = imageToBitmap(frame)
        if (bitmap == null) {
            isRecognizing.set(false)
            return
        }

        // The user-selected rectangle is the video frame. OCR is restricted
        // to its lower portion so app titles, comments and page text outside
        // the video frame are never considered subtitle candidates.
        val videoLeft = (regionLeft * bitmap.width).toInt().coerceIn(0, bitmap.width - 1)
        val videoTop = (regionTop * bitmap.height).toInt().coerceIn(0, bitmap.height - 1)
        val videoRight = ((regionLeft + regionWidth) * bitmap.width).toInt().coerceIn(videoLeft + 1, bitmap.width)
        val videoBottom = ((regionTop + regionHeight) * bitmap.height).toInt().coerceIn(videoTop + 1, bitmap.height)
        val videoCrop = Bitmap.createBitmap(bitmap, videoLeft, videoTop,
            videoRight - videoLeft, videoBottom - videoTop)
        bitmap.recycle()

        val scanTop = (videoCrop.height * 0.35).toInt().coerceIn(0, videoCrop.height - 1)
        val scan = Bitmap.createBitmap(videoCrop, 0, scanTop,
            videoCrop.width, videoCrop.height - scanTop)
        videoCrop.recycle()

        val activeRecognizer = recognizer
        if (activeRecognizer == null) {
            scan.recycle()
            isRecognizing.set(false)
            return
        }
        activeRecognizer.process(InputImage.fromBitmap(scan, 0))
            .addOnSuccessListener { result ->
                val candidates = result.textBlocks.flatMap { it.lines }
                    .filter { line ->
                        val box = line.boundingBox
                        box != null && line.text.trim().length >= 2 &&
                            box.centerY() >= scan.height * 0.35
                    }
                val chosen = candidates.maxByOrNull { it.boundingBox?.bottom ?: -1 }
                val box = chosen?.boundingBox
                if (box != null) {
                    val frameW = frame.width.toDouble()
                    val frameH = frame.height.toDouble()
                    val lineTop = videoTop + scanTop + box.top
                    val lineBottom = videoTop + scanTop + box.bottom
                    val padX = (box.width() * 0.18).toInt().coerceAtLeast((frameW * 0.015).toInt())
                    val padY = (box.height() * 1.2).toInt().coerceAtLeast((frameH * 0.008).toInt())
                    val leftPx = (videoLeft + box.left - padX).coerceAtLeast(videoLeft)
                    val rightPx = (videoLeft + box.right + padX).coerceAtMost(videoRight)
                    val topPx = (lineTop - padY).coerceAtLeast(videoTop)
                    val bottomPx = (lineBottom + padY).coerceAtMost(videoBottom)
                    regionLeft = leftPx / frameW
                    regionTop = topPx / frameH
                    regionWidth = ((rightPx - leftPx) / frameW).coerceAtLeast(0.05)
                    regionHeight = ((bottomPx - topPx) / frameH).coerceAtLeast(0.025)
                    regionWidth = regionWidth.coerceAtMost(1.0 - regionLeft)
                    regionHeight = regionHeight.coerceAtMost(1.0 - regionTop)
                    autoDetectionFinished = true
                    CaptionEventBridge.emitRegion(regionLeft, regionTop, regionWidth, regionHeight)
                    CaptionEventBridge.emit(chosen.text.trim())
                }
            }
            .addOnFailureListener { error ->
                CaptionEventBridge.emitError(error.message ?: "Automatic subtitle-area detection failed.")
            }
            .addOnCompleteListener {
                scan.recycle()
                isRecognizing.set(false)
                if (isStopping) closeRecognizerSafely()
            }
    }

    private fun recognizeSelectedRegion(frame: Image) {
        val bitmap = imageToBitmap(frame)
        if (bitmap == null) {
            isRecognizing.set(false)
            return
        }
        val left = (regionLeft * bitmap.width).toInt().coerceIn(0, bitmap.width - 1)
        val top = (regionTop * bitmap.height).toInt().coerceIn(0, bitmap.height - 1)
        val right = ((regionLeft + regionWidth) * bitmap.width).toInt().coerceIn(left + 1, bitmap.width)
        val bottom = ((regionTop + regionHeight) * bitmap.height).toInt().coerceIn(top + 1, bitmap.height)
        val crop = Bitmap.createBitmap(bitmap, left, top, right - left, bottom - top)
        bitmap.recycle()

        val activeRecognizer = recognizer
        if (activeRecognizer == null) {
            crop.recycle()
            isRecognizing.set(false)
            return
        }
        activeRecognizer.process(InputImage.fromBitmap(crop, 0))
            .addOnSuccessListener { result ->
                val lines = result.textBlocks.flatMap { block -> block.lines }.map { it.text.trim() }
                    .filter { it.isNotEmpty() }
                if (lines.isNotEmpty()) CaptionEventBridge.emit(lines.joinToString(" "))
            }
            .addOnFailureListener { error ->
                CaptionEventBridge.emitError(error.message ?: "Subtitle text recognition failed.")
            }
            .addOnCompleteListener {
                crop.recycle()
                isRecognizing.set(false)
                if (isStopping) closeRecognizerSafely()
            }
    }

    private fun imageToBitmap(image: Image): Bitmap? {
        val plane = image.planes.firstOrNull() ?: return null
        val buffer = plane.buffer
        val pixelStride = plane.pixelStride
        val rowStride = plane.rowStride
        val width = image.width
        val height = image.height
        if (pixelStride < 4 || rowStride < width * pixelStride) return null
        val bytes = ByteArray(buffer.remaining())
        buffer.get(bytes)
        val pixels = IntArray(width * height)
        for (y in 0 until height) {
            for (x in 0 until width) {
                val offset = y * rowStride + x * pixelStride
                if (offset + 3 >= bytes.size) return null
                val red = bytes[offset].toInt() and 0xff
                val green = bytes[offset + 1].toInt() and 0xff
                val blue = bytes[offset + 2].toInt() and 0xff
                val alpha = bytes[offset + 3].toInt() and 0xff
                pixels[y * width + x] = (alpha shl 24) or (red shl 16) or (green shl 8) or blue
            }
        }
        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }

    @Suppress("DEPRECATION")
    private fun readProjectionIntent(intent: Intent): Intent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
            intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
        else intent.getParcelableExtra(EXTRA_RESULT_DATA)

    @Suppress("DEPRECATION")
    private fun getDisplayMetrics(): DisplayMetrics {
        val metrics = DisplayMetrics()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = getSystemService(WindowManager::class.java).currentWindowMetrics.bounds
            metrics.widthPixels = bounds.width()
            metrics.heightPixels = bounds.height()
            metrics.densityDpi = resources.displayMetrics.densityDpi
        } else {
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager).defaultDisplay.getRealMetrics(metrics)
        }
        return metrics
    }

    private fun stopCapture() {
        if (isStopping) return
        isStopping = true
        isPaused = false
        try {
            virtualDisplay?.release()
            virtualDisplay = null
            imageReader?.setOnImageAvailableListener(null, null)
            imageReader?.close()
            imageReader = null
            (getSystemService(Context.DISPLAY_SERVICE) as DisplayManager)
                .unregisterDisplayListener(displayListener)
            projection?.unregisterCallback(projectionCallback)
            projection?.stop()
            projection = null
        } catch (_: Exception) { }
        workerThread?.quitSafely()
        workerThread = null
        workerHandler = null
        closeRecognizerSafely()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun closeRecognizerSafely() {
        if (isRecognizing.get()) return
        try { recognizer?.close() } catch (_: Exception) { }
        recognizer = null
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL_ID, "Screen translation capture",
                NotificationManager.IMPORTANCE_LOW).apply {
                description = "Visible notification while screen capture and subtitle reading are active"
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, CHANNEL_ID) else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        return builder.setContentTitle("AS LIVE TRANSLATOR")
            .setContentText(if (autoDetectRegion && !autoDetectionFinished) "Finding subtitle area automatically." else "Reading subtitles in the selected video area.")
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setOngoing(true).build()
    }

    override fun onDestroy() {
        if (!isStopping) {
            isStopping = true
            try {
                virtualDisplay?.release()
                imageReader?.close()
                (getSystemService(Context.DISPLAY_SERVICE) as DisplayManager)
                    .unregisterDisplayListener(displayListener)
                projection?.unregisterCallback(projectionCallback)
                projection?.stop()
            } catch (_: Exception) { }
            workerThread?.quitSafely()
            closeRecognizerSafely()
            virtualDisplay = null
            imageReader = null
            projection = null
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
