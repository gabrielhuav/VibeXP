import 'dart:math' as math;

/// Filtro biquad (segundo orden) en forma directa I.
///
/// Fórmulas del "Audio EQ Cookbook" de Robert Bristow-Johnson.
class Biquad {
  Biquad._(this._b0, this._b1, this._b2, this._a1, this._a2);

  /// Pasa bajas Butterworth (q = 1/√2) con frecuencia de corte [cutoffHz].
  factory Biquad.lowPass(
    double sampleRate,
    double cutoffHz, {
    double q = math.sqrt1_2,
  }) {
    final w0 = 2 * math.pi * cutoffHz / sampleRate;
    final cosW = math.cos(w0);
    final alpha = math.sin(w0) / (2 * q);
    final a0 = 1 + alpha;
    return Biquad._(
      ((1 - cosW) / 2) / a0,
      (1 - cosW) / a0,
      ((1 - cosW) / 2) / a0,
      (-2 * cosW) / a0,
      (1 - alpha) / a0,
    );
  }

  /// Pasa altas Butterworth (q = 1/√2) con frecuencia de corte [cutoffHz].
  factory Biquad.highPass(
    double sampleRate,
    double cutoffHz, {
    double q = math.sqrt1_2,
  }) {
    final w0 = 2 * math.pi * cutoffHz / sampleRate;
    final cosW = math.cos(w0);
    final alpha = math.sin(w0) / (2 * q);
    final a0 = 1 + alpha;
    return Biquad._(
      ((1 + cosW) / 2) / a0,
      -(1 + cosW) / a0,
      ((1 + cosW) / 2) / a0,
      (-2 * cosW) / a0,
      (1 - alpha) / a0,
    );
  }

  final double _b0, _b1, _b2, _a1, _a2;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  double process(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}
