package lk.`as`.translatenew1

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "lk.as.translatenew1/capture"
        private const val EVENTS = "lk.as.translatenew1/captions"
        private const val REQUEST_MEDIA_PROJECTION = 4107
    }

    private var pendingProjectionResult: MethodChannel.Result? = null
    private var captureChannel: MethodChannel? = null
    private var projectionConsentData: Intent? = null
    private var projectionResultCode: Int? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        captureChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        captureChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestScreenCapturePermission" -> requestScreenCapturePermission(result)
                "startScreenCapture" -> startScreenCapture(call.arguments as? Map<*, *>, result)
                "startAudioCapture" -> startAudioCapture(result)
                "stopAudioCapture" -> stopAudioCapture(result)
                "stopScreenCapture" -> stopScreenCapture(result)
                "pauseScreenCapture" -> controlScreenCapture(ScreenCaptureService.ACTION_PAUSE, result)
                "resumeScreenCapture" -> controlScreenCapture(ScreenCaptureService.ACTION_RESUME, result)
                "getAndroidVersion" -> result.success(Build.VERSION.SDK_INT)
                "hasOverlayPermission" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        android.provider.Settings.canDrawOverlays(this)
                )
                "openOverlaySettings" -> openOverlaySettings(result)
                "showSubtitleOverlay" -> showSubtitleOverlay(call.arguments as? String, result)
                "hideSubtitleOverlay" -> hideSubtitleOverlay(result)
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS)
            .setStreamHandler(CaptionEventBridge)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "lk.as.translatenew1/audio")
            .setStreamHandler(AudioEventBridge)
    }


    private fun openOverlaySettings(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            android.provider.Settings.canDrawOverlays(this)) {
            result.success(true)
            return
        }
        try {
            val intent = Intent(
                android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                android.net.Uri.parse("package:$packageName")
            )
            startActivity(intent)
            result.success(true)
        } catch (exception: Exception) {
            result.error("OVERLAY_SETTINGS_FAILED", exception.message, null)
        }
    }

    private fun showSubtitleOverlay(text: String?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !android.provider.Settings.canDrawOverlays(this)) {
            result.error("OVERLAY_PERMISSION_REQUIRED", "Allow display over other apps first.", null)
            return
        }
        if (text.isNullOrBlank()) {
            result.error("EMPTY_SUBTITLE", "Subtitle text is empty.", null)
            return
        }
        try {
            val overlayIntent = Intent(this, SubtitleOverlayService::class.java).apply {
                action = SubtitleOverlayService.ACTION_SHOW
                putExtra(SubtitleOverlayService.EXTRA_TEXT, text)
            }
            startService(overlayIntent)
            result.success(true)
        } catch (exception: Exception) {
            result.error("OVERLAY_SHOW_FAILED", exception.message, null)
        }
    }

    private fun hideSubtitleOverlay(result: MethodChannel.Result) {
        try {
            val overlayIntent = Intent(this, SubtitleOverlayService::class.java).apply {
                action = SubtitleOverlayService.ACTION_HIDE
            }
            startService(overlayIntent)
            result.success(true)
        } catch (exception: Exception) {
            result.error("OVERLAY_HIDE_FAILED", exception.message, null)
        }
    }

    private fun requestScreenCapturePermission(result: MethodChannel.Result) {
        if (pendingProjectionResult != null) {
            result.error("REQUEST_IN_PROGRESS", "A screen-capture permission request is already active.", null)
            return
        }
        val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        pendingProjectionResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(manager.createScreenCaptureIntent(), REQUEST_MEDIA_PROJECTION)
        } catch (exception: Exception) {
            pendingProjectionResult = null
            result.error("PROJECTION_REQUEST_FAILED", exception.message, null)
        }
    }

    private fun startScreenCapture(args: Map<*, *>?, result: MethodChannel.Result) {
        val consentData = projectionConsentData
        val resultCode = projectionResultCode
        if (consentData == null || resultCode != Activity.RESULT_OK) {
            result.error("CONSENT_REQUIRED", "Request screen-capture permission before starting.", null)
            return
        }

        val left = (args?.get("left") as? Number)?.toDouble()
        val top = (args?.get("top") as? Number)?.toDouble()
        val width = (args?.get("width") as? Number)?.toDouble()
        val height = (args?.get("height") as? Number)?.toDouble()
        if (left == null || top == null || width == null || height == null ||
            !left.isFinite() || !top.isFinite() || !width.isFinite() || !height.isFinite() ||
            left < 0 || top < 0 || width <= 0 || height <= 0 ||
            left + width > 1 || top + height > 1) {
            result.error("INVALID_VIDEO_REGION", "Select a valid video rectangle before capture.", null)
            return
        }

        try {
            val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                action = ScreenCaptureService.ACTION_START
                putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, resultCode)
                putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, consentData)
                putExtra(ScreenCaptureService.EXTRA_REGION_LEFT, left)
                putExtra(ScreenCaptureService.EXTRA_REGION_TOP, top)
                putExtra(ScreenCaptureService.EXTRA_REGION_WIDTH, width)
                putExtra(ScreenCaptureService.EXTRA_REGION_HEIGHT, height)
                putExtra(ScreenCaptureService.EXTRA_AUTO_DETECT, call.arguments.let { (it as? Map<*, *>)?.get("autoDetect") as? Boolean } ?: false)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(serviceIntent)
            else startService(serviceIntent)

            projectionConsentData = null
            projectionResultCode = null
            result.success(true)
        } catch (exception: Exception) {
            result.error("CAPTURE_START_FAILED", exception.message, null)
        }
    }



    private fun startAudioCapture(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error("AUDIO_CAPTURE_UNSUPPORTED", "Internal audio capture requires Android 10 or later.", null)
            return
        }
        val consentData = projectionConsentData
        val resultCode = projectionResultCode
        if (consentData == null || resultCode != Activity.RESULT_OK) {
            result.error("CONSENT_REQUIRED", "Request screen-capture permission before starting audio capture.", null)
            return
        }
        try {
            val serviceIntent = Intent(this, AudioPlaybackCaptureService::class.java).apply {
                action = AudioPlaybackCaptureService.ACTION_START
                putExtra(AudioPlaybackCaptureService.EXTRA_RESULT_CODE, resultCode)
                putExtra(AudioPlaybackCaptureService.EXTRA_RESULT_DATA, consentData)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(serviceIntent)
            else startService(serviceIntent)
            projectionConsentData = null
            projectionResultCode = null
            result.success(true)
        } catch (exception: Exception) {
            result.error("AUDIO_CAPTURE_START_FAILED", exception.message, null)
        }
    }

    private fun stopAudioCapture(result: MethodChannel.Result) {
        try {
            val serviceIntent = Intent(this, AudioPlaybackCaptureService::class.java).apply {
                action = AudioPlaybackCaptureService.ACTION_STOP
            }
            startService(serviceIntent)
            result.success(true)
        } catch (exception: Exception) {
            result.error("AUDIO_CAPTURE_STOP_FAILED", exception.message, null)
        }
    }

    private fun controlScreenCapture(action: String, result: MethodChannel.Result) {
        try {
            val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                this.action = action
            }
            startService(serviceIntent)
            result.success(true)
        } catch (exception: Exception) {
            result.error("CAPTURE_CONTROL_FAILED", exception.message, null)
        }
    }

    private fun stopScreenCapture(result: MethodChannel.Result) {
        try {
            val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                action = ScreenCaptureService.ACTION_STOP
            }
            startService(serviceIntent)
            projectionConsentData = null
            projectionResultCode = null
            result.success(true)
        } catch (exception: Exception) {
            result.error("CAPTURE_STOP_FAILED", exception.message, null)
        }
    }

    @Deprecated("Deprecated in Android, retained for Flutter activity result compatibility.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_MEDIA_PROJECTION) return
        val callback = pendingProjectionResult
        pendingProjectionResult = null
        if (resultCode == Activity.RESULT_OK && data != null) {
            projectionConsentData = data
            projectionResultCode = resultCode
            callback?.success(mapOf("granted" to true))
        } else {
            projectionConsentData = null
            projectionResultCode = null
            callback?.success(mapOf("granted" to false))
        }
    }

    override fun onDestroy() {
        pendingProjectionResult = null
        projectionConsentData = null
        projectionResultCode = null
        captureChannel?.setMethodCallHandler(null)
        captureChannel = null
        super.onDestroy()
    }
}
