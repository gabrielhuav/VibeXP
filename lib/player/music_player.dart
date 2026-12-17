import 'package:flutter/foundation.dart';

import '../native/native_bridge.dart';
import 'app_mode.dart';
import 'song.dart';
import 'vibe_settings.dart';

/// Todo lo que las pantallas necesitan del reproductor.
///
/// La versión real es [PlayerController]; las pruebas usan una falsa.
abstract class MusicPlayer extends ChangeNotifier {
  String get appName;
  String get appVersion;

  List<Song> get songs;
  int? get currentIndex;
  Song? get currentSong;

  /// Título y artista a mostrar (con textos de relleno si no hay canción).
  String get title;
  String get artist;

  bool get isPlaying;
  bool get isShuffle;
  bool get isRepeatOne;

  /// Volumen multimedia del teléfono (0.0 a 1.0).
  double get volume;

  Duration get duration;

  /// Posición actual; se actualiza varias veces por segundo.
  ValueListenable<Duration> get position;

  /// Verdadero mientras se analizan los graves de una canción.
  bool get isAnalyzing;

  /// Nivel de graves (0.0 a 1.0) en un momento de la canción actual.
  /// Regresa null si todavía no hay mapa de vibración.
  double? bassLevelAt(Duration position);

  VibeSettings get settings;
  VibratorInfo get vibrator;

  AppMode get mode;
  Future<void> setMode(AppMode mode);

  Future<void> togglePlay();
  Future<void> next();
  Future<void> previous();
  Future<void> seek(Duration position);
  Future<void> setVolume(double value);
  Future<void> toggleShuffle();
  Future<void> toggleRepeat();
  Future<void> playAt(int index);

  /// Abre el selector de archivos. Regresa cuántas canciones se agregaron.
  Future<int> pickAndAddSongs();
  Future<void> removeSong(int index);

  Future<void> updateSettings(VibeSettings settings);

  /// Vibración corta al tocar un botón (si está activada).
  void tapFeedback();

  /// Vibra un patrón corto para probar la intensidad.
  Future<void> testVibration();
}
