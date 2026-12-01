package lk.as.translatenew1

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "lk.as.translatenew1/capture"
        private const val REQUEST_MEDIA_PROJECTION = 4107
    }

    private var pendingProjectionResult: MethodChannel.Result? = null
    private var captureChannel: MethodChannel? = null
    private var projectionConsentData: Intent? = null
    private var projectionResultCode: Int? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        captureChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )

        captureChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestScreenCapturePermission" -> requestScreenCapturePermission(result)
                "startScreenCapture" -> startScreenCapture(result)
                "stopScreenCapture" -> stopScreenCapture(result)
                "getAndroidVersion" -> result.success(Build.VERSION.SDK_INT)
                else -> result.notImplemented()
            }
        }
    }

    private fun requestScreenCapturePermission(result: MethodChannel.Result) {
        if (pendingProjectionResult != null) {
            result.error("REQUEST_IN_PROGRESS", "A screen-capture permission request is already active.", null)
            return
        }

        val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE)
            as MediaProjectionManager
        pendingProjectionResult = result

        try {
            @Suppress("DEPRECATION")
            startActivityForResult(manager.createScreenCaptureIntent(), REQUEST_MEDIA_PROJECTION)
        } catch (exception: Exception) {
            pendingProjectionResult = null
            result.error(
                "PROJECTION_REQUEST_FAILED",
                exception.message ?: "Unable to request screen capture permission.",
                null
            )
        }
    }

    private fun startScreenCapture(result: MethodChannel.Result) {
        val consentData = projectionConsentData
        val resultCode = projectionResultCode
        if (consentData == null || resultCode != Activity.RESULT_OK) {
            result.error("CONSENT_REQUIRED", "Request screen-capture permission before starting.", null)
            return
        }

        try {
            val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                action = ScreenCaptureService.ACTION_START
                putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, resultCode)
                putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, consentData)
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }

            // A MediaProjection consent token is single-use. A new session must
            // request fresh user consent rather than reusing this Intent.
            projectionConsentData = null
            projectionResultCode = null
            result.success(true)
        } catch (exception: Exception) {
            result.error(
                "CAPTURE_START_FAILED",
                exception.message ?: "Unable to start screen capture.",
                null
            )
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
            result.error(
                "CAPTURE_STOP_FAILED",
                exception.message ?: "Unable to stop screen capture.",
                null
            )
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
