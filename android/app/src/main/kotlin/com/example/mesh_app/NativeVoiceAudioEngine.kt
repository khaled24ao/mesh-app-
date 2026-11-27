package com.example.mesh_app

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Native Android low-latency voice capture & playback engine.
 * Captures 16 kHz mono PCM in 20 ms frames (320 samples) and compresses
 * to 4-bit IMA-ADPCM (~64 kbps, 164 bytes/frame) for fast mesh transmission.
 */
class NativeVoiceAudioEngine(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/voice_audio"
        const val EVENT_CHANNEL = "com.example.mesh_app/voice_audio_events"
        const val SAMPLE_RATE = 16000
        const val SAMPLES_PER_FRAME = 320 // 20ms at 16kHz
    }

    private val audioManager: AudioManager by lazy {
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }
    private val mainHandler = Handler(Looper.getMainLooper())
    private val capturing = AtomicBoolean(false)
    @Volatile
    private var muted = false

    private var eventSink: EventChannel.EventSink? = null
    private var audioRecord: AudioRecord? = null
    private var audioTrack: AudioTrack? = null
    private var captureThread: Thread? = null

    fun registerWith(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startCapture" -> {
                startCapture()
                result.success(true)
            }
            "stopCapture" -> {
                stopCapture()
                result.success(true)
            }
            "playFrame" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes != null) {
                    playFrame(bytes)
                }
                result.success(true)
            }
            "setMuted" -> {
                muted = call.argument<Boolean>("muted") ?: false
                result.success(true)
            }
            "setSpeaker" -> {
                val speakerOn = call.argument<Boolean>("speakerOn") ?: false
                setSpeaker(speakerOn)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    @SuppressLint("MissingPermission")
    private fun startCapture() {
        if (capturing.get()) return
        val minBuf = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(SAMPLES_PER_FRAME * 4)

        try {
            audioRecord = AudioRecord(
                MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBuf
            )
            if (audioRecord?.state != AudioRecord.STATE_INITIALIZED) {
                audioRecord?.release()
                audioRecord = null
                return
            }
            ensureAudioTrack()
            audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
            capturing.set(true)
            audioRecord?.startRecording()

            captureThread = Thread {
                val pcmBuffer = ShortArray(SAMPLES_PER_FRAME)
                val encoder = ImaAdpcmState()
                while (capturing.get()) {
                    val read = audioRecord?.read(pcmBuffer, 0, SAMPLES_PER_FRAME) ?: -1
                    if (read == SAMPLES_PER_FRAME && !muted) {
                        val encoded = encoder.encodeFrame(pcmBuffer)
                        mainHandler.post {
                            eventSink?.success(encoded)
                        }
                    }
                }
            }.apply {
                name = "MeshVoiceCapture"
                start()
            }
        } catch (_: Exception) {
            stopCapture()
        }
    }

    private fun stopCapture() {
        capturing.set(false)
        try {
            captureThread?.join(200)
        } catch (_: Exception) {
        }
        captureThread = null
        try {
            audioRecord?.stop()
        } catch (_: Exception) {
        }
        audioRecord?.release()
        audioRecord = null
        releaseAudioTrack()
        try {
            audioManager.mode = AudioManager.MODE_NORMAL
        } catch (_: Exception) {
        }
    }

    private fun ensureAudioTrack() {
        if (audioTrack != null) return
        val minBuf = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(SAMPLES_PER_FRAME * 4)

        audioTrack = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(minBuf)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } else {
            @Suppress("DEPRECATION")
            AudioTrack(
                AudioManager.STREAM_VOICE_CALL,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBuf,
                AudioTrack.MODE_STREAM
            )
        }
        audioTrack?.play()
    }

    private fun releaseAudioTrack() {
        try {
            audioTrack?.stop()
        } catch (_: Exception) {
        }
        audioTrack?.release()
        audioTrack = null
    }

    private fun playFrame(bytes: ByteArray) {
        ensureAudioTrack()
        val pcm = ImaAdpcmState.decodeFrame(bytes)
        audioTrack?.write(pcm, 0, pcm.size)
    }

    @Suppress("DEPRECATION")
    private fun setSpeaker(speakerOn: Boolean) {
        try {
            audioManager.isSpeakerphoneOn = speakerOn
        } catch (_: Exception) {
        }
    }

    fun dispose() {
        stopCapture()
    }
}

/**
 * Lightweight IMA-ADPCM codec for 16 kHz mono 20 ms voice frames.
 * Header (4 bytes): 2-byte initial sample (little-endian) + 1-byte step index + 1-byte reserved,
 * followed by packed 4-bit nibbles (160 bytes for 320 samples -> 164 bytes total).
 */
private class ImaAdpcmState {
    private var predictor = 0
    private var stepIndex = 0

    fun encodeFrame(pcm: ShortArray): ByteArray {
        val out = ByteArray(4 + (pcm.size + 1) / 2)
        // Store state header so each frame is independently decodable over lossy links.
        out[0] = (predictor and 0xFF).toByte()
        out[1] = ((predictor shr 8) and 0xFF).toByte()
        out[2] = stepIndex.coerceIn(0, 88).toByte()
        out[3] = 0

        var outIdx = 4
        var highNibble = false
        var currentByte = 0

        for (sample in pcm) {
            val nibble = encodeSample(sample.toInt())
            if (!highNibble) {
                currentByte = nibble and 0x0F
                highNibble = true
            } else {
                currentByte = currentByte or ((nibble and 0x0F) shl 4)
                out[outIdx++] = currentByte.toByte()
                highNibble = false
            }
        }
        if (highNibble) {
            out[outIdx] = currentByte.toByte()
        }
        return out
    }

    private fun encodeSample(sample: Int): Int {
        var step = STEP_TABLE[stepIndex]
        var diff = sample - predictor
        var nibble = 0
        if (diff < 0) {
            nibble = 8
            diff = -diff
        }
        if (diff >= step) {
            nibble = nibble or 4
            diff -= step
        }
        if (diff >= (step shr 1)) {
            nibble = nibble or 2
            diff -= (step shr 1)
        }
        if (diff >= (step shr 2)) {
            nibble = nibble or 1
        }

        var delta = step shr 3
        if ((nibble and 4) != 0) delta += step
        if ((nibble and 2) != 0) delta += step shr 1
        if ((nibble and 1) != 0) delta += step shr 2
        if ((nibble and 8) != 0) predictor -= delta else predictor += delta
        predictor = predictor.coerceIn(-32768, 32767)
        stepIndex = (stepIndex + INDEX_TABLE[nibble]).coerceIn(0, 88)
        return nibble
    }

    companion object {
        private val INDEX_TABLE = intArrayOf(
            -1, -1, -1, -1, 2, 4, 6, 8,
            -1, -1, -1, -1, 2, 4, 6, 8
        )
        private val STEP_TABLE = intArrayOf(
            7, 8, 9, 10, 11, 12, 13, 14, 16, 17,
            19, 21, 23, 25, 28, 31, 34, 37, 41, 45,
            50, 55, 60, 66, 73, 80, 88, 97, 107, 118,
            130, 143, 157, 173, 190, 209, 230, 253, 279, 307,
            337, 371, 408, 449, 494, 544, 598, 658, 724, 796,
            876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066,
            2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358,
            5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
            15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767
        )

        fun decodeFrame(data: ByteArray): ShortArray {
            if (data.size <= 4) return ShortArray(0)
            var predictor = ((data[1].toInt() shl 8) or (data[0].toInt() and 0xFF)).toShort().toInt()
            var stepIndex = (data[2].toInt() and 0xFF).coerceIn(0, 88)
            val payloadBytes = data.size - 4
            val pcm = ShortArray(payloadBytes * 2)
            var outIdx = 0

            for (i in 4 until data.size) {
                val b = data[i].toInt() and 0xFF
                val nibbles = intArrayOf(b and 0x0F, (b shr 4) and 0x0F)
                for (nibble in nibbles) {
                    val step = STEP_TABLE[stepIndex]
                    var delta = step shr 3
                    if ((nibble and 4) != 0) delta += step
                    if ((nibble and 2) != 0) delta += step shr 1
                    if ((nibble and 1) != 0) delta += step shr 2
                    if ((nibble and 8) != 0) predictor -= delta else predictor += delta
                    predictor = predictor.coerceIn(-32768, 32767)
                    stepIndex = (stepIndex + INDEX_TABLE[nibble]).coerceIn(0, 88)
                    pcm[outIdx++] = predictor.toShort()
                }
            }
            return pcm
        }
    }
}
