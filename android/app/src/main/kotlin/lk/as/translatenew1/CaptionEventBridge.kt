package lk.`as`.translatenew1

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/** Streams recognized subtitle text to Flutter without storing captured frames. */
object CaptionEventBridge : EventChannel.StreamHandler {
    @Volatile private var sink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    fun emit(text: String) {
        if (text.isBlank()) return
        mainHandler.post { sink?.success(mapOf("type" to "caption", "text" to text)) }
    }

    fun emitRegion(left: Double, top: Double, width: Double, height: Double) {
        mainHandler.post {
            sink?.success(mapOf("type" to "region", "left" to left, "top" to top,
                "width" to width, "height" to height))
        }
    }

    fun emitError(message: String) {
        mainHandler.post { sink?.error("CAPTION_OCR_ERROR", message, null) }
    }
}
