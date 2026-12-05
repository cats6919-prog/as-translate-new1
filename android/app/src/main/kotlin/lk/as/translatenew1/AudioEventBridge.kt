package lk.`as`.translatenew1

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/** Streams short WAV chunks from Android playback capture to Flutter. */
object AudioEventBridge : EventChannel.StreamHandler {
    @Volatile private var sink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
    override fun onCancel(arguments: Any?) { sink = null }

    fun emit(wav: ByteArray) {
        mainHandler.post { sink?.success(wav) }
    }

    fun emitError(message: String) {
        mainHandler.post { sink?.error("AUDIO_CAPTURE_ERROR", message, null) }
    }
}
