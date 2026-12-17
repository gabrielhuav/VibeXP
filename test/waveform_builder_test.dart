import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reproductor_retro/audio/vibration_map.dart';
import 'package:reproductor_retro/audio/waveform_builder.dart';

/// Mapa de 1 s: 100 ms fuerte, 100 ms nada, repetido.
VibrationMap pulses() {
  final levels = Uint8List(50);
  for (var i = 0; i < levels.length; i++) {
    levels[i] = (i ~/ 5).isEven ? 255 : 0;
  }
  return VibrationMap(frameMs: 20, levels: levels);
}

void main() {
  test('dura exactamente la ventana pedida', () {
    final w = WaveformBuilder.build(pulses(), positionMs: 0, windowMs: 3000);
    expect(w.totalMs, 3000);
  });

  test('junta tramos iguales (pocos datos para el motor)', () {
    final w = WaveformBuilder.build(pulses(), positionMs: 0, windowMs: 1000);
    expect(w.timings, [100, 100, 100, 100, 100, 100, 100, 100, 100, 100]);
    expect(w.amplitudes, [255, 0, 255, 0, 255, 0, 255, 0, 255, 0]);
  });

  test('empieza a la mitad de un cuadro sin perder tiempo', () {
    final w = WaveformBuilder.build(pulses(), positionMs: 30, windowMs: 200);
    expect(w.timings, [70, 100, 30]);
    expect(w.amplitudes, [255, 0, 255]);
  });

  test('el desfase Bluetooth retrasa la vibración', () {
    final w = WaveformBuilder.build(
      pulses(),
      positionMs: 0,
      delayMs: 150,
      windowMs: 400,
    );
    // Los primeros 150 ms aún no "suena" nada por Bluetooth.
    expect(w.timings.first, 150);
    expect(w.amplitudes.first, 0);
    expect(w.timings[1], 100);
    expect(w.amplitudes[1], 255);
  });

  test('desfase negativo adelanta la vibración', () {
    final w = WaveformBuilder.build(
      pulses(),
      positionMs: 0,
      delayMs: -50,
      windowMs: 200,
    );
    expect(w.timings, [50, 100, 50]);
    expect(w.amplitudes, [255, 0, 255]);
  });

  test('la intensidad baja la fuerza', () {
    final full = WaveformBuilder.build(pulses(), positionMs: 0, windowMs: 100);
    final half = WaveformBuilder.build(
      pulses(),
      positionMs: 0,
      windowMs: 100,
      intensity: 0.5,
    );
    expect(half.amplitudes.first, lessThan(full.amplitudes.first));
    expect(half.amplitudes.first, greaterThan(0));
  });

  test('intensidad cero no vibra', () {
    final w = WaveformBuilder.build(
      pulses(),
      positionMs: 0,
      windowMs: 1000,
      intensity: 0,
    );
    expect(w.isSilent, isTrue);
    expect(w.totalMs, 1000);
  });

  test('sin control de fuerza solo prende o apaga', () {
    final levels = Uint8List.fromList([255, 128, 40, 0]);
    final map = VibrationMap(frameMs: 20, levels: levels);
    final w = WaveformBuilder.build(
      map,
      positionMs: 0,
      windowMs: 80,
      amplitudeControl: false,
    );
    expect(w.amplitudes.toSet().difference({0, 255}), isEmpty);
    expect(w.amplitudes.first, 255);
    expect(w.amplitudes.last, 0);
  });

  test('después del final de la canción no vibra', () {
    // La canción dura 1000 ms: de ahí en adelante todo es cero.
    final w = WaveformBuilder.build(pulses(), positionMs: 1000, windowMs: 500);
    expect(w.timings, [500]);
    expect(w.amplitudes, [0]);
  });
}
