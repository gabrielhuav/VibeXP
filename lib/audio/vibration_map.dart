import 'dart:typed_data';

/// Mapa de vibración: un nivel (0 a 255) por cada cuadro de [frameMs] ms.
///
/// Se calcula una sola vez por canción, antes de reproducirla, para que la
/// vibración vaya a tiempo con la música y no tenga retraso.
class VibrationMap {
  VibrationMap({required this.frameMs, required this.levels})
    : assert(frameMs > 0);

  /// Duración de cada cuadro en milisegundos.
  final int frameMs;

  /// Nivel de graves por cuadro: 0 = nada, 255 = máximo.
  final Uint8List levels;

  int get durationMs => levels.length * frameMs;

  /// Nivel (0.0 a 1.0) en la posición [positionMs]. Fuera del mapa da 0.
  double levelAt(int positionMs) {
    if (positionMs < 0 || levels.isEmpty) return 0;
    final i = positionMs ~/ frameMs;
    if (i >= levels.length) return 0;
    return levels[i] / 255.0;
  }

  static const _magic = 0x56494231; // "VIB1"

  /// Formato binario simple para guardar el mapa en caché.
  Uint8List toBytes() {
    final out = ByteData(12 + levels.length);
    out.setUint32(0, _magic);
    out.setUint32(4, frameMs);
    out.setUint32(8, levels.length);
    final bytes = out.buffer.asUint8List();
    bytes.setRange(12, 12 + levels.length, levels);
    return bytes;
  }

  /// Lee un mapa guardado con [toBytes]. Regresa null si está dañado.
  static VibrationMap? fromBytes(Uint8List bytes) {
    if (bytes.length < 12) return null;
    final data = ByteData.sublistView(bytes);
    if (data.getUint32(0) != _magic) return null;
    final frameMs = data.getUint32(4);
    final count = data.getUint32(8);
    if (frameMs == 0 || bytes.length != 12 + count) return null;
    return VibrationMap(
      frameMs: frameMs,
      levels: Uint8List.fromList(bytes.sublist(12)),
    );
  }
}
