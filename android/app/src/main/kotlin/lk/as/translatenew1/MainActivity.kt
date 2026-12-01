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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        captureChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )

        captureChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestScreenCapturePermission" -> requestScreenCapturePermission(result)
                "getAndroidVersion" -> result.success(Build.VERSION.SDK_INT)
                else -> result.notImplemented()
            }
        }
    }

    private fun requestScreenCapturePermission(result: MethodChannel.Result) {
        if (pendingProjectionResult != null) {
            result.error(
                "REQUEST_IN_PROGRESS",
                "A screen-capture permission request is already active.",
                null
            )
            return
        }

        val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE)
            as MediaProjectionManager

        pendingProjectionResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(
                manager.createScreenCaptureIntent(),
                REQUEST_MEDIA_PROJECTION
            )
        } catch (exception: Exception) {
            pendingProjectionResult = null
            result.error(
                "PROJECTION_REQUEST_FAILED",
                exception.message ?: "Unable to request screen capture permission.",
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
            // Consent data is deliberately not persisted. A later capture service
            // must consume it in the same app session and stop on user request.
            callback?.success(
                mapOf(
                    "granted" to true,
                    "resultCode" to resultCode,
                    "consentData" to data
                )
            )
        } else {
            callback?.success(mapOf("granted" to false))
        }
    }

    override fun onDestroy() {
        pendingProjectionResult = null
        captureChannel?.setMethodCallHandler(null)
        captureChannel = null
        super.onDestroy()
    }
}
