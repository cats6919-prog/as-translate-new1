package lk.`as`.translatenew1

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioFormat
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.MediaRecorder
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.IBinder
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean

/** Captures only playback audio that the source app and Android allow to be captured. */
class AudioPlaybackCaptureService : Service() {
    companion object {
        const val ACTION_START = "lk.as.translatenew1.action.START_AUDIO_CAPTURE"
        const val ACTION_STOP = "lk.as.translatenew1.action.STOP_AUDIO_CAPTURE"
        const val EXTRA_RESULT_CODE = "audio_projection_result_code"
        const val EXTRA_RESULT_DATA = "audio_projection_result_data"
        private const val CHANNEL_ID = "as_translate_audio_capture"
        private const val NOTIFICATION_ID = 4110
        private const val SAMPLE_RATE = 16000
        private const val CHUNK_SECONDS = 8
    }

    private var projection: MediaProjection? = null
    private var recorder: AudioRecord? = null
    private var captureThread: Thread? = null
    private val running = AtomicBoolean(false)

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> startCapture(intent)
            ACTION_STOP -> stopCapture()
            else -> stopCapture()
        }
        return START_NOT_STICKY
    }

    private fun startCapture(intent: Intent) {
        if (running.get()) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            AudioEventBridge.emitError("Internal audio capture requires Android 10 or later.")
            stopSelf()
            return
        }
        val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, 0)
        val data = readProjectionIntent(intent)
        if (resultCode == 0 || data == null) {
            AudioEventBridge.emitError("Screen-capture permission is required.")
            stopSelf()
            return
        }

        try {
            createNotificationChannel()
            val notification = buildNotification()
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION
            )
            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val activeProjection = manager.getMediaProjection(resultCode, data)
                ?: throw IllegalStateException("Could not initialize Android audio capture.")
            projection = activeProjection
            activeProjection.registerCallback(object : MediaProjection.Callback() {
                override fun onStop() { stopCapture() }
            }, android.os.Handler(mainLooper))

            val config = AudioPlaybackCaptureConfiguration.Builder(activeProjection)
                .addMatchingUsage(android.media.AudioAttributes.USAGE_MEDIA)
                .addMatchingUsage(android.media.AudioAttributes.USAGE_GAME)
                .build()
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(SAMPLE_RATE)
                .setChannelMask(AudioFormat.CHANNEL_IN_MONO)
                .build()
            val minBuffer = AudioRecord.getMinBufferSize(
                SAMPLE_RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT
            )
            if (minBuffer <= 0) throw IllegalStateException("Android audio recorder is unavailable.")
            val audioRecord = AudioRecord.Builder()
                .setAudioFormat(format)
                .setBufferSizeInBytes(maxOf(minBuffer * 2, SAMPLE_RATE * 2))
                .setAudioPlaybackCaptureConfig(config)
                .build()
            if (audioRecord.state != AudioRecord.STATE_INITIALIZED) {
                audioRecord.release()
                throw IllegalStateException("Could not initialize playback audio capture.")
            }
            recorder = audioRecord
            running.set(true)
            audioRecord.startRecording()
            captureThread = Thread({ readAudioChunks(audioRecord) }, "AsTranslateAudioReader").apply { start() }
        } catch (error: Exception) {
            AudioEventBridge.emitError(error.message ?: "Internal audio capture could not start.")
            stopCapture()
        }
    }

    private fun readAudioChunks(audioRecord: AudioRecord) {
        val samplesPerChunk = SAMPLE_RATE * CHUNK_SECONDS
        val buffer = ShortArray(4096)
        val chunk = ByteArrayOutputStream(samplesPerChunk * 2)
        var samples = 0
        try {
            while (running.get()) {
                val count = audioRecord.read(buffer, 0, buffer.size)
                if (count < 0) throw IllegalStateException("Audio capture read failed ($count).")
                if (count == 0) continue
                val bytes = ByteBuffer.allocate(count * 2).order(ByteOrder.LITTLE_ENDIAN)
                for (i in 0 until count) bytes.putShort(buffer[i])
                chunk.write(bytes.array())
                samples += count
                if (samples >= samplesPerChunk) {
                    AudioEventBridge.emit(toWav(chunk.toByteArray()))
                    chunk.reset()
                    samples = 0
                }
            }
        } catch (error: Exception) {
            if (running.get()) AudioEventBridge.emitError(error.message ?: "Audio capture stopped unexpectedly.")
        }
    }

    private fun toWav(pcm: ByteArray): ByteArray {
        val total = 36 + pcm.size
        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(Charsets.US_ASCII))
        header.putInt(total)
        header.put("WAVE".toByteArray(Charsets.US_ASCII))
        header.put("fmt ".toByteArray(Charsets.US_ASCII))
        header.putInt(16)
        header.putShort(1)
        header.putShort(1)
        header.putInt(SAMPLE_RATE)
        header.putInt(SAMPLE_RATE * 2)
        header.putShort(2)
        header.putShort(16)
        header.put("data".toByteArray(Charsets.US_ASCII))
        header.putInt(pcm.size)
        return header.array() + pcm
    }

    private fun stopCapture() {
        if (!running.getAndSet(false)) {
            stopSelf()
            return
        }
        try { recorder?.stop() } catch (_: Exception) { }
        try { recorder?.release() } catch (_: Exception) { }
        recorder = null
        try { projection?.stop() } catch (_: Exception) { }
        projection = null
        captureThread?.interrupt()
        captureThread = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    @Suppress("DEPRECATION")
    private fun readProjectionIntent(intent: Intent): Intent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
            intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
        else intent.getParcelableExtra(EXTRA_RESULT_DATA)

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Video voice translation", NotificationManager.IMPORTANCE_LOW)
            )
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, CHANNEL_ID) else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        return builder.setContentTitle("AS LIVE TRANSLATOR")
            .setContentText("Capturing permitted video playback audio for transcription.")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true).build()
    }

    override fun onDestroy() {
        if (running.get()) stopCapture()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
