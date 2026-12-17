import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reproductor_retro/audio/bass_analyzer.dart';
import 'package:reproductor_retro/audio/vibration_map.dart';

const double fs = 4000; // frecuencia de muestreo de las señales de prueba

Float32List tone(double hz, double seconds, {double amp = 0.8}) {
  final n = (fs * seconds).round();
  return Float32List.fromList(
    List.generate(n, (i) => amp * math.sin(2 * math.pi * hz * i / fs)),
  );
}

double mean(Iterable<int> xs) =>
    xs.isEmpty ? 0 : xs.reduce((a, b) => a + b) / xs.length;

void main() {
  const analyzer = BassAnalyzer();

  test('un grave de 60 Hz vibra fuerte', () {
    final map = analyzer.analyze(tone(60, 2), fs);
    // Se ignora el primer cuadro (el filtro apenas arranca).
    final body = map.levels.skip(5);
    expect(mean(body), greaterThan(150));
  });

  test('un agudo de 1 kHz casi no vibra', () {
    final map = analyzer.analyze(tone(1000, 2), fs);
    // Se ignoran los primeros 100 ms: el arranque brusco del tono es un "clic".
    expect(map.levels.skip(5).reduce(math.max), lessThan(10));
  });

  test('un tono de 300 Hz (medio) vibra mucho menos que uno de 80 Hz', () {
    final low = analyzer.analyze(tone(80, 2, amp: 0.3), fs);
    final mid = analyzer.analyze(tone(300, 2, amp: 0.3), fs);
    expect(mean(mid.levels.skip(5)), lessThan(mean(low.levels.skip(5)) * 0.5));
  });

  test('el silencio no vibra', () {
    final map = analyzer.analyze(Float32List(8000), fs);
    expect(map.levels.every((v) => v == 0), isTrue);
  });

  test('golpes de bombo cada 500 ms se ven como picos y valles', () {
    // Agudo continuo + golpe grave de 100 ms cada 500 ms.
    final n = (fs * 3).round();
    final s = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / fs;
      final inKick = (t % 0.5) < 0.1;
      s[i] =
          0.3 * math.sin(2 * math.pi * 1200 * t) +
          (inKick ? 0.7 * math.sin(2 * math.pi * 55 * t) : 0);
    }
    final map = analyzer.analyze(s, fs);
    int levelAtMs(int ms) => map.levels[ms ~/ map.frameMs];
    for (var k = 1; k < 5; k++) {
      final kick = levelAtMs(k * 500 + 50); // en medio del golpe
      final gap = levelAtMs(k * 500 + 400); // en el hueco
      expect(kick, greaterThan(150), reason: 'golpe $k');
      expect(gap, lessThan(kick ~/ 3), reason: 'hueco $k');
    }
  });

  test('graves bajitos no se inflan al máximo', () {
    // Muy poco grave en toda la canción: la referencia mínima evita
    // que la normalización lo convierta en vibración fuerte.
    final map = analyzer.analyze(tone(60, 2, amp: 0.01), fs);
    expect(mean(map.levels.skip(5)), lessThan(60));
  });

  test('el mapa cubre toda la canción', () {
    final map = analyzer.analyze(tone(60, 1.01), fs);
    expect(map.frameMs, 20);
    expect(map.levels.length, 51); // 1010 ms / 20 ms, redondeado arriba
  });

  test('funciona con otra frecuencia de muestreo (2 kHz)', () {
    final n = 2000 * 2;
    final s = Float32List.fromList(
      List.generate(n, (i) => 0.8 * math.sin(2 * math.pi * 50 * i / 2000)),
    );
    final map = analyzer.analyze(s, 2000);
    expect(mean(map.levels.skip(5)), greaterThan(150));
  });

  test('el mapa se guarda y se lee igual', () {
    final map = analyzer.analyze(tone(60, 1), fs);
    final copy = VibrationMap.fromBytes(map.toBytes())!;
    expect(copy.frameMs, map.frameMs);
    expect(copy.levels, map.levels);
    expect(VibrationMap.fromBytes(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
