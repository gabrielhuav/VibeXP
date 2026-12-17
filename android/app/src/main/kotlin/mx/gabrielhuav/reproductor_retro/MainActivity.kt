package mx.gabrielhuav.reproductor_retro

import android.content.Context
import android.media.AudioManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Actividad principal. Extiende AudioServiceActivity para que la música siga
 * sonando en segundo plano, y abre un canal con Flutter para:
 *  - decodificar la canción y sacar los graves (análisis previo),
 *  - leer título y artista,
 *  - mover el motor de vibración,
 *  - leer y cambiar el volumen multimedia del teléfono (como el original).
 */
class MainActivity : AudioServiceActivity() {

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var vibe: VibeEngine? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val engine = VibeEngine(applicationContext)
        vibe = engine

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "appInfo" -> {
                            val info = packageManager.getPackageInfo(packageName, 0)
                            result.success(
                                mapOf(
                                    "name" to applicationInfo.loadLabel(packageManager).toString(),
                                    "packageName" to packageName,
                                    "version" to (info.versionName ?: ""),
                                )
                            )
                        }

                        "vibratorInfo" -> result.success(engine.info())

                        "getVolume" -> {
                            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                            val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                            result.success(am.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble() / max)
                        }

                        "setVolume" -> {
                            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                            val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                            val v = (call.argument<Double>("value") ?: 1.0).coerceIn(0.0, 1.0)
                            am.setStreamVolume(AudioManager.STREAM_MUSIC, Math.round(v * max).toInt(), 0)
                            result.success(null)
                        }

                        "vibrate" -> {
                            val timings = call.argument<IntArray>("timings") ?: IntArray(0)
                            val amps = call.argument<IntArray>("amplitudes") ?: IntArray(0)
                            engine.play(timings, amps)
                            result.success(null)
                        }

                        "stopVibration" -> {
                            engine.stop()
                            result.success(null)
                        }

                        "tap" -> {
                            engine.tap(call.argument<Double>("intensity") ?: 1.0)
                            result.success(null)
                        }

                        "readTags" -> {
                            val source = call.argument<String>("source")!!
                            worker.execute {
                                val tags = runCatching { AudioTools.readTags(applicationContext, toUri(source)) }
                                main.post {
                                    tags.fold({ result.success(it) }, { result.error("tags", it.message, null) })
                                }
                            }
                        }

                        "decodeForBass" -> {
                            val source = call.argument<String>("source")!!
                            val targetRate = call.argument<Int>("targetRate") ?: 2000
                            worker.execute {
                                val decoded = runCatching {
                                    AudioTools.decodeForBass(applicationContext, toUri(source), targetRate)
                                }
                                main.post {
                                    decoded.fold(
                                        {
                                            result.success(
                                                mapOf("sampleRate" to it.sampleRate, "samples" to it.samples)
                                            )
                                        },
                                        { result.error("decode", it.message, null) },
                                    )
                                }
                            }
                        }

                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("native", e.message, null)
                }
            }
    }

    override fun onDestroy() {
        vibe?.stop()
        super.onDestroy()
    }

    private fun toUri(source: String): Uri =
        if (source.startsWith("/")) Uri.fromFile(File(source)) else Uri.parse(source)

    companion object {
        const val CHANNEL = "vibexp/native"
    }
}
