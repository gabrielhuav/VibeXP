import 'dart:math' as math;

import 'vibration_map.dart';

/// Un tramo de vibración listo para el motor del teléfono:
/// cada par (tiempo en ms, fuerza 0-255) se ejecuta en orden.
class Waveform {
  const Waveform(this.timings, this.amplitudes);

  final List<int> timings;
  final List<int> amplitudes;

  int get totalMs => timings.fold(0, (a, b) => a + b);

  bool get isSilent => amplitudes.every((a) => a == 0);
}

/// Convierte una parte del [VibrationMap] en un [Waveform].
class WaveformBuilder {
  const WaveformBuilder._();

  /// [positionMs]: dónde va la canción ahora.
  /// [delayMs]: desfase para audífonos Bluetooth. Positivo = la vibración
  ///   llega después (porque el sonido por Bluetooth llega tarde).
  /// [intensity]: 0.0 a 1.0.
  /// [amplitudeControl]: si el motor acepta fuerza variable. Si no,
  ///   solo prende o apaga según un umbral.
  static Waveform build(
    VibrationMap map, {
    required int positionMs,
    int delayMs = 0,
    double intensity = 1.0,
    int windowMs = 6000,
    bool amplitudeControl = true,
    int minAmplitude = 30,
    int quantizeStep = 8,
  }) {
    final timings = <int>[];
    final amplitudes = <int>[];
    final k = intensity.clamp(0.0, 1.0);

    int ampFor(double level) {
      if (k <= 0) return 0;
      if (amplitudeControl) {
        final v = level * k;
        if (v < 0.04) return 0;
        final raw = minAmplitude + (255 - minAmplitude) * v;
        final q = (raw / quantizeStep).round() * quantizeStep;
        return q.clamp(minAmplitude, 255);
      }
      final threshold = 0.65 - 0.45 * k;
      return level >= threshold ? 255 : 0;
    }

    void push(int ms, int amp) {
      if (ms <= 0) return;
      if (amplitudes.isNotEmpty && amplitudes.last == amp) {
        timings[timings.length - 1] += ms;
      } else {
        timings.add(ms);
        amplitudes.add(amp);
      }
    }

    var t = 0;
    while (t < windowMs) {
      final mapT = positionMs - delayMs + t;
      int chunk;
      double level;
      if (mapT < 0) {
        chunk = -mapT;
        level = 0;
      } else if (mapT >= map.durationMs) {
        chunk = windowMs - t;
        level = 0;
      } else {
        final frame = mapT ~/ map.frameMs;
        chunk = (frame + 1) * map.frameMs - mapT;
        level = map.levels[frame] / 255.0;
      }
      chunk = math.min(chunk, windowMs - t);
      push(chunk, ampFor(level));
      t += chunk;
    }
    return Waveform(timings, amplitudes);
  }
}
