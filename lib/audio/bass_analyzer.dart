import 'dart:math' as math;
import 'dart:typed_data';

import 'biquad.dart';
import 'vibration_map.dart';

/// Ajustes del análisis de graves.
class BassAnalyzerConfig {
  const BassAnalyzerConfig({
    this.lowHz = 20,
    this.highHz = 150,
    this.frameMs = 20,
    this.releaseMs = 90,
    this.gate = 0.12,
    this.minReference = 0.03,
    this.transientBoost = 0.6,
  });

  /// Banda de graves que se convierte en vibración.
  final double lowHz;
  final double highHz;

  /// Duración de cada cuadro del mapa.
  final int frameMs;

  /// Qué tan rápido se apaga la vibración después de un golpe.
  final double releaseMs;

  /// Debajo de este nivel (0 a 1) no vibra, para no zumbar con ruido.
  final double gate;

  /// Nivel mínimo de graves (RMS, escala 0 a 1) que cuenta como "fuerte".
  /// Evita que una canción sin graves vibre al máximo por la normalización.
  final double minReference;

  /// Cuánto se resaltan los golpes (bombo) sobre los graves sostenidos.
  final double transientBoost;
}

/// Convierte audio (mono, ya muestreado a pocos kHz) en un [VibrationMap].
///
/// Pasos:
/// 1. Filtra la banda de graves (por defecto 20 a 150 Hz).
/// 2. Mide la energía (RMS) de cada cuadro.
/// 3. Normaliza con el percentil 95 para que cada canción use toda la escala.
/// 4. Suaviza la caída y resalta los golpes.
/// 5. Aplica una compuerta para que el ruido bajo no vibre.
class BassAnalyzer {
  const BassAnalyzer([this.config = const BassAnalyzerConfig()]);

  final BassAnalyzerConfig config;

  /// Sube este número cuando cambie el algoritmo, para invalidar la caché.
  static const int version = 1;

  VibrationMap analyze(Float32List samples, double sampleRate) {
    final c = config;
    final frameLen = math.max(1, (sampleRate * c.frameMs / 1000).round());
    final frameCount = (samples.length / frameLen).ceil();
    final levels = Uint8List(frameCount);
    if (frameCount == 0) {
      return VibrationMap(frameMs: c.frameMs, levels: levels);
    }

    // 1) Banda de graves: pasa altas de 2.º orden + pasa bajas de 4.º orden.
    final nyquist = sampleRate / 2;
    final hp = Biquad.highPass(sampleRate, math.min(c.lowHz, nyquist * 0.9));
    final lp1 = Biquad.lowPass(sampleRate, math.min(c.highHz, nyquist * 0.9));
    final lp2 = Biquad.lowPass(sampleRate, math.min(c.highHz, nyquist * 0.9));

    // 2) RMS por cuadro.
    final rms = Float64List(frameCount);
    for (var f = 0; f < frameCount; f++) {
      final start = f * frameLen;
      final end = math.min(start + frameLen, samples.length);
      var sum = 0.0;
      for (var i = start; i < end; i++) {
        final y = lp2.process(lp1.process(hp.process(samples[i])));
        sum += y * y;
      }
      rms[f] = math.sqrt(sum / math.max(1, end - start));
    }

    // 3) Referencia: percentil 95 de los cuadros con sonido.
    final voiced = rms.where((v) => v > 1e-5).toList()..sort();
    if (voiced.isEmpty) {
      return VibrationMap(frameMs: c.frameMs, levels: levels);
    }
    final p95 = voiced[((voiced.length - 1) * 0.95).round()];
    final reference = math.max(p95, c.minReference);

    // 4) Envolvente con caída suave + resalte de golpes.
    final decay = math.exp(-c.frameMs / c.releaseMs);
    var envelope = 0.0;
    var average = 0.0;
    final avgAlpha = 1 - math.exp(-c.frameMs / 150.0);
    for (var f = 0; f < frameCount; f++) {
      final v = math.min(1.0, rms[f] / reference);
      envelope = math.max(v, envelope * decay);
      final onset = math.max(0.0, v - average);
      average += avgAlpha * (v - average);
      var out = 0.8 * envelope + c.transientBoost * onset;
      out = out.clamp(0.0, 1.0);

      // 5) Compuerta y curva para que los golpes se sientan más.
      if (out < c.gate) {
        out = 0;
      } else {
        out = math.pow((out - c.gate) / (1 - c.gate), 1.3).toDouble();
      }
      levels[f] = (out * 255).round().clamp(0, 255);
    }
    return VibrationMap(frameMs: c.frameMs, levels: levels);
  }
}
