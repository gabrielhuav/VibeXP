package mx.gabrielhuav.reproductor_retro

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Motor de vibración. Flutter le manda tramos ya calculados
 * (tiempos en ms + fuerza 0-255) y aquí solo se ejecutan.
 */
class VibeEngine(context: Context) {

    private val vibrator: Vibrator =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

    private val hasAmplitudeControl: Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()

    fun info(): Map<String, Any> = mapOf(
        "hasVibrator" to vibrator.hasVibrator(),
        "hasAmplitudeControl" to hasAmplitudeControl,
        "sdk" to Build.VERSION.SDK_INT,
    )

    /** Ejecuta un tramo de vibración de la música. */
    fun play(timings: IntArray, amplitudes: IntArray) {
        if (!vibrator.hasVibrator() || timings.isEmpty() || timings.size != amplitudes.size) return
        if (amplitudes.all { it == 0 }) {
            vibrator.cancel()
            return
        }
        val t = LongArray(timings.size) { timings[it].toLong().coerceAtLeast(0) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val a = IntArray(amplitudes.size) { amplitudes[it].coerceIn(0, 255) }
            vibrateAsMedia(VibrationEffect.createWaveform(t, a, -1))
        } else {
            // Android 7: solo prende/apaga. El patrón empieza en "apagado".
            val pattern = ArrayList<Long>()
            var on = false
            pattern.add(0L)
            for (i in t.indices) {
                val segOn = amplitudes[i] > 0
                if (segOn == on) {
                    pattern[pattern.size - 1] = pattern.last() + t[i]
                } else {
                    pattern.add(t[i])
                    on = segOn
                }
            }
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern.toLongArray(), -1)
        }
    }

    fun stop() = vibrator.cancel()

    /** Toquecito corto para los botones. */
    fun tap(intensity: Double) {
        if (!vibrator.hasVibrator() || intensity <= 0.0) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val amp = if (hasAmplitudeControl) {
                (70 + 185 * intensity.coerceIn(0.0, 1.0)).toInt().coerceIn(1, 255)
            } else {
                VibrationEffect.DEFAULT_AMPLITUDE
            }
            vibrator.vibrate(VibrationEffect.createOneShot(22, amp))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(22)
        }
    }

    private fun vibrateAsMedia(effect: VibrationEffect) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            vibrator.vibrate(
                effect,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
        }
    }
}
