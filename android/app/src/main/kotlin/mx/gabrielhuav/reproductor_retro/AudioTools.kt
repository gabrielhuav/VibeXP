package mx.gabrielhuav.reproductor_retro

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/** Resultado de [AudioTools.decodeForBass]: audio mono a pocos kHz. */
class DecodedAudio(val sampleRate: Double, val samples: FloatArray)

object AudioTools {

    /** Duración máxima que se analiza (para no gastar memoria). */
    private const val MAX_SECONDS = 20 * 60

    /** Título, artista y duración (si el archivo los trae). */
    fun readTags(context: Context, uri: Uri): Map<String, Any?> {
        val r = MediaMetadataRetriever()
        try {
            r.setDataSource(context, uri)
            return mapOf(
                "title" to r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE),
                "artist" to r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST),
                "durationMs" to r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull(),
                "fileName" to displayName(context, uri),
            )
        } finally {
            r.release()
        }
    }

    private fun displayName(context: Context, uri: Uri): String? {
        if (uri.scheme == "file") return uri.lastPathSegment
        return runCatching {
            context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) it.getString(0) else null
            }
        }.getOrNull()
    }

    /**
     * Decodifica la canción completa, la pasa a mono, le quita los agudos
     * (pasa bajas de 400 Hz) y la reduce a ~[targetRate] muestras por segundo.
     * El análisis fino de graves (20-150 Hz) se hace después en Dart.
     */
    fun decodeForBass(context: Context, uri: Uri, targetRate: Int): DecodedAudio {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(context, uri, null)
            var track = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                if (f.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) {
                    track = i
                    format = f
                    break
                }
            }
            require(track >= 0 && format != null) { "El archivo no tiene audio" }
            extractor.selectTrack(track)

            val mime = format.getString(MediaFormat.KEY_MIME)!!
            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var isFloat = false
            var factor = max(1, (sampleRate.toDouble() / targetRate).roundToInt())
            var lowPass = LowPass(sampleRate.toDouble(), 400.0)
            val out = FloatBuilder()
            val maxOut = MAX_SECONDS * (sampleRate / factor + 1)
            var acc = 0.0
            var accCount = 0

            val info = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            while (!outputDone) {
                if (!inputDone) {
                    val inIndex = codec.dequeueInputBuffer(10_000)
                    if (inIndex >= 0) {
                        val buffer = codec.getInputBuffer(inIndex)!!
                        val size = extractor.readSampleData(buffer, 0)
                        if (size < 0) {
                            codec.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(inIndex, 0, size, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }

                val outIndex = codec.dequeueOutputBuffer(info, 10_000)
                when {
                    outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val f = codec.outputFormat
                        sampleRate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        isFloat = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                            f.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                            f.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
                        factor = max(1, (sampleRate.toDouble() / targetRate).roundToInt())
                        lowPass = LowPass(sampleRate.toDouble(), 400.0)
                    }
                    outIndex >= 0 -> {
                        if (info.size > 0) {
                            val buffer = codec.getOutputBuffer(outIndex)!!
                            buffer.position(info.offset)
                            buffer.limit(info.offset + info.size)
                            val ch = max(1, channels)
                            if (isFloat) {
                                val fb = buffer.slice().order(ByteOrder.nativeOrder()).asFloatBuffer()
                                val frames = fb.remaining() / ch
                                for (i in 0 until frames) {
                                    var sum = 0f
                                    for (c in 0 until ch) sum += fb.get()
                                    val y = lowPass.process((sum / ch).toDouble())
                                    acc += y; accCount++
                                    if (accCount == factor) { out.add((acc / factor).toFloat()); acc = 0.0; accCount = 0 }
                                }
                            } else {
                                val sb = buffer.slice().order(ByteOrder.nativeOrder()).asShortBuffer()
                                val frames = sb.remaining() / ch
                                for (i in 0 until frames) {
                                    var sum = 0
                                    for (c in 0 until ch) sum += sb.get()
                                    val y = lowPass.process(sum / (ch * 32768.0))
                                    acc += y; accCount++
                                    if (accCount == factor) { out.add((acc / factor).toFloat()); acc = 0.0; accCount = 0 }
                                }
                            }
                        }
                        codec.releaseOutputBuffer(outIndex, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0 || out.size >= maxOut) {
                            outputDone = true
                        }
                    }
                }
            }
            return DecodedAudio(sampleRate.toDouble() / factor, out.toArray())
        } finally {
            runCatching { codec?.stop() }
            runCatching { codec?.release() }
            extractor.release()
        }
    }

    /** Pasa bajas Butterworth de 2.º orden (biquad). */
    private class LowPass(sampleRate: Double, cutoff: Double) {
        private val b0: Double
        private val b1: Double
        private val b2: Double
        private val a1: Double
        private val a2: Double
        private var x1 = 0.0
        private var x2 = 0.0
        private var y1 = 0.0
        private var y2 = 0.0

        init {
            val w0 = 2 * PI * cutoff / sampleRate
            val alpha = sin(w0) / (2 * (1 / sqrt(2.0)))
            val cosW = cos(w0)
            val a0 = 1 + alpha
            b0 = ((1 - cosW) / 2) / a0
            b1 = (1 - cosW) / a0
            b2 = ((1 - cosW) / 2) / a0
            a1 = (-2 * cosW) / a0
            a2 = (1 - alpha) / a0
        }

        fun process(x: Double): Double {
            val y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2 = x1; x1 = x; y2 = y1; y1 = y
            return y
        }
    }

    /** Arreglo de floats que crece sin cajas (más rápido que ArrayList<Float>). */
    private class FloatBuilder {
        private var data = FloatArray(1 shl 16)
        var size = 0
            private set

        fun add(v: Float) {
            if (size == data.size) data = data.copyOf(data.size * 2)
            data[size++] = v
        }

        fun toArray(): FloatArray = data.copyOf(size)
    }
}
