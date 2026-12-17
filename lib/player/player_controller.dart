import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import '../audio/bass_analyzer.dart';
import '../audio/vibration_map.dart';
import '../audio/waveform_builder.dart';
import '../native/native_bridge.dart';
import 'app_mode.dart';
import 'library_store.dart';
import 'music_player.dart';
import 'song.dart';
import 'vibe_settings.dart';

/// Reproductor real: just_audio (con segundo plano) + vibración por graves.
class PlayerController extends MusicPlayer with WidgetsBindingObserver {
  PlayerController._(this._native, this._store, this._info);

  /// Crea el reproductor y carga la biblioteca guardada.
  static Future<PlayerController> create({
    required NativeBridge native,
    required AppInfo info,
  }) async {
    final store = await LibraryStore.open();
    final c = PlayerController._(native, store, info);
    await c._init();
    return c;
  }

  final NativeBridge _native;
  final LibraryStore _store;
  final AppInfo _info;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _subs = [];

  List<Song> _songs = [];
  VibeSettings _settings = const VibeSettings();
  AppMode _mode = AppMode.phone;
  VibratorInfo _vibrator = const VibratorInfo(
    hasVibrator: false,
    hasAmplitudeControl: false,
  );
  double _volume = 1;
  bool _analyzing = false;
  bool _foreground = true;
  int? _lastIndex;

  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  Timer? _uiTimer;
  Timer? _vibeTimer;
  bool _vibrating = false;

  /// Mapas de vibración en memoria (por id de canción).
  final Map<String, VibrationMap> _maps = {};
  final Map<String, Future<VibrationMap?>> _pending = {};
  static const _analyzer = BassAnalyzer();

  /// Ventana de vibración que se manda al motor y cada cuánto se renueva.
  static const _windowMs = 6000;
  static const _refreshEvery = Duration(milliseconds: 4000);

  // ------------------------------------------------------------------
  // Arranque
  // ------------------------------------------------------------------

  Future<void> _init() async {
    WidgetsBinding.instance.addObserver(this);
    _songs = _store.loadSongs();
    _settings = _store.loadSettings();
    _mode = _store.loadMode();
    try {
      _vibrator = await _native.vibratorInfo();
      _volume = await _native.getVolume();
    } catch (_) {}

    await _player.setLoopMode(LoopMode.all);

    _subs.add(
      _player.playerStateStream.listen((_) {
        _syncVibration();
        _syncUiTimer();
        notifyListeners();
      }),
    );
    _subs.add(_player.currentIndexStream.listen(_onIndexChanged));
    _subs.add(_player.durationStream.listen((_) => notifyListeners()));
    _subs.add(
      _player.shuffleModeEnabledStream.listen((_) => notifyListeners()),
    );
    _subs.add(_player.loopModeStream.listen((_) => notifyListeners()));
    // Saltos de posición (repetir una, pasar a la siguiente, buscar).
    _subs.add(
      _player.positionDiscontinuityStream.listen((_) {
        _position.value = _player.position;
        _syncVibration();
      }),
    );

    if (_songs.isNotEmpty) {
      final start = _store.loadLastIndex().clamp(0, _songs.length - 1);
      try {
        await _player.setAudioSources(
          _songs.map(_sourceFor).toList(),
          initialIndex: start,
          preload: false,
        );
      } catch (e) {
        debugPrint('No se pudo cargar la biblioteca: $e');
      }
    }
    _syncUiTimer();
  }

  AudioSource _sourceFor(Song s) => AudioSource.uri(
    s.source.startsWith('/') ? Uri.file(s.source) : Uri.parse(s.source),
    tag: MediaItem(id: s.id, title: s.title, artist: s.artist),
  );

  // ------------------------------------------------------------------
  // Estado para las pantallas
  // ------------------------------------------------------------------

  @override
  String get appName => _info.name;
  @override
  String get appVersion => _info.version;
  @override
  List<Song> get songs => List.unmodifiable(_songs);
  @override
  int? get currentIndex => _songs.isEmpty ? null : _player.currentIndex;
  @override
  Song? get currentSong {
    final i = currentIndex;
    return (i == null || i >= _songs.length) ? null : _songs[i];
  }

  @override
  String get title => currentSong?.title ?? 'Sin canciones';
  @override
  String get artist => currentSong?.artist ?? 'Carga música del dispositivo';
  @override
  bool get isPlaying => _player.playing;
  @override
  bool get isShuffle => _player.shuffleModeEnabled;
  @override
  bool get isRepeatOne => _player.loopMode == LoopMode.one;
  @override
  double get volume => _volume;
  @override
  Duration get duration => _player.duration ?? Duration.zero;
  @override
  ValueListenable<Duration> get position => _position;
  @override
  bool get isAnalyzing => _analyzing;
  @override
  VibeSettings get settings => _settings;
  @override
  VibratorInfo get vibrator => _vibrator;
  @override
  AppMode get mode => _mode;

  @override
  double? bassLevelAt(Duration position) {
    final s = currentSong;
    if (s == null) return null;
    return _maps[s.id]?.levelAt(position.inMilliseconds);
  }

  // ------------------------------------------------------------------
  // Controles
  // ------------------------------------------------------------------

  @override
  Future<void> setMode(AppMode mode) async {
    _mode = mode;
    notifyListeners();
    await _store.saveMode(mode);
  }

  @override
  Future<void> togglePlay() async {
    if (_songs.isEmpty) return;
    if (_player.playing) {
      await _player.pause();
      return;
    }
    final s = currentSong;
    if (s != null) await _analyzeWithBanner(s);
    unawaited(_player.play());
  }

  @override
  Future<void> next() async {
    if (_songs.isEmpty) return;
    final i = _player.nextIndex;
    if (i == null) return;
    await _analyzeWithBanner(_songs[i]);
    await _player.seekToNext();
  }

  @override
  Future<void> previous() async {
    if (_songs.isEmpty) return;
    final i = _player.previousIndex;
    if (i == null) {
      await seek(Duration.zero);
      return;
    }
    await _analyzeWithBanner(_songs[i]);
    await _player.seekToPrevious();
  }

  @override
  Future<void> seek(Duration position) async {
    if (_songs.isEmpty) return;
    _position.value = position;
    await _player.seek(position);
    _syncVibration();
  }

  @override
  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    notifyListeners();
    try {
      await _native.setVolume(_volume);
    } catch (_) {}
  }

  @override
  Future<void> toggleShuffle() async {
    final on = !_player.shuffleModeEnabled;
    if (on) await _player.shuffle();
    await _player.setShuffleModeEnabled(on);
  }

  @override
  Future<void> toggleRepeat() =>
      _player.setLoopMode(isRepeatOne ? LoopMode.all : LoopMode.one);

  @override
  Future<void> playAt(int index) async {
    if (index < 0 || index >= _songs.length) return;
    await _analyzeWithBanner(_songs[index]);
    await _player.seek(Duration.zero, index: index);
    unawaited(_player.play());
  }

  @override
  Future<int> pickAndAddSongs() async {
    final files = await FilePicker.pickFiles(
      type: FileType.audio,
      androidOptions: const FilePickerAndroidOptions(
        safOptions: AndroidSAFOptions(
          grant: AndroidSAFGrant.lifetime,
          persistGrant: true,
          copyToCache: false,
        ),
      ),
    );
    if (files.isEmpty) return 0;

    final known = _songs.map((s) => s.source).toSet();
    final added = <Song>[];
    for (final f in files) {
      final source = f.path ?? f.uri.toString();
      if (!known.add(source)) continue;
      SongTags tags = const SongTags();
      try {
        tags = await _native.readTags(source);
      } catch (_) {}
      final fileName = tags.fileName ?? f.name;
      final dot = fileName.lastIndexOf('.');
      added.add(
        Song(
          id: '${DateTime.now().microsecondsSinceEpoch}_${added.length}',
          source: source,
          title:
              tags.title ?? (dot > 0 ? fileName.substring(0, dot) : fileName),
          artist: tags.artist ?? 'Memoria del Teléfono',
        ),
      );
    }
    if (added.isEmpty) return 0;

    final firstNew = _songs.length;
    _songs = [..._songs, ...added];
    await _store.saveSongs(_songs);
    if (firstNew == 0) {
      await _player.setAudioSources(
        _songs.map(_sourceFor).toList(),
        preload: false,
      );
    } else {
      await _player.addAudioSources(added.map(_sourceFor).toList());
    }
    notifyListeners();
    // Como el original: al cargar música empieza a sonar la primera nueva.
    await playAt(firstNew);
    return added.length;
  }

  @override
  Future<void> removeSong(int index) async {
    if (index < 0 || index >= _songs.length) return;
    final song = _songs[index];
    _songs = [..._songs]..removeAt(index);
    await _store.saveSongs(_songs);
    await _player.removeAudioSourceAt(index);
    _maps.remove(song.id);
    try {
      final f = await _cacheFile(song);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    if (_songs.isEmpty) await _player.stop();
    notifyListeners();
  }

  @override
  Future<void> updateSettings(VibeSettings settings) async {
    _settings = settings;
    notifyListeners();
    _syncVibration();
    await _store.saveSettings(settings);
  }

  @override
  void tapFeedback() {
    if (!_settings.buttonVibration || !_vibrator.hasVibrator) return;
    _native.tap(_settings.intensity).catchError((_) {});
    // El toque interrumpe la vibración de la música: se retoma enseguida.
    if (_vibrating) {
      Timer(const Duration(milliseconds: 60), _syncVibration);
    }
  }

  @override
  Future<void> testVibration() async {
    // 4 golpes de bombo de prueba con la intensidad elegida.
    final levels = Uint8List(50);
    for (var i = 0; i < levels.length; i++) {
      levels[i] = (i % 12) < 4 ? 255 : 0;
    }
    final w = WaveformBuilder.build(
      VibrationMap(frameMs: 20, levels: levels),
      positionMs: 0,
      windowMs: 1000,
      intensity: _settings.intensity,
      amplitudeControl: _vibrator.hasAmplitudeControl,
    );
    try {
      await _native.vibrate(w);
    } catch (_) {}
  }

  // ------------------------------------------------------------------
  // Análisis de graves (antes de reproducir) y caché
  // ------------------------------------------------------------------

  void _onIndexChanged(int? index) {
    if (index == null || index >= _songs.length) return;
    if (index != _lastIndex) {
      _lastIndex = index;
      _store.saveLastIndex(index);
    }
    _position.value = _player.position;
    notifyListeners();
    final song = _songs[index];
    if (!_maps.containsKey(song.id)) {
      // Pasó sola a otra canción y su mapa no estaba listo:
      // se pausa un momento, se analiza y se sigue (para no ir desfasado).
      () async {
        final wasPlaying = _player.playing;
        if (wasPlaying) await _player.pause();
        await _analyzeWithBanner(song);
        if (wasPlaying && currentSong?.id == song.id) {
          unawaited(_player.play());
        }
      }();
    } else {
      _syncVibration();
    }
    _prefetchNext();
  }

  /// Analiza por adelantado la siguiente canción para que no haya espera.
  void _prefetchNext() {
    final n = _player.nextIndex;
    if (n != null && n < _songs.length) {
      _mapFor(_songs[n]);
    }
  }

  Future<void> _analyzeWithBanner(Song song) async {
    if (_maps.containsKey(song.id)) return;
    _analyzing = true;
    notifyListeners();
    try {
      await _mapFor(song);
    } finally {
      _analyzing = false;
      notifyListeners();
    }
  }

  Future<File> _cacheFile(Song song) async {
    final dir = await getApplicationCacheDirectory();
    return File('${dir.path}/vibemaps/v${BassAnalyzer.version}_${song.id}.bin');
  }

  Future<VibrationMap?> _mapFor(Song song) {
    final ready = _maps[song.id];
    if (ready != null) return Future.value(ready);
    return _pending.putIfAbsent(song.id, () async {
      try {
        final file = await _cacheFile(song);
        if (await file.exists()) {
          final cached = VibrationMap.fromBytes(await file.readAsBytes());
          if (cached != null) return _maps[song.id] = cached;
        }
        final audio = await _native.decodeForBass(song.source);
        final samples = audio.samples;
        final rate = audio.sampleRate;
        final map = await Isolate.run(() => _analyzer.analyze(samples, rate));
        _maps[song.id] = map;
        await file.parent.create(recursive: true);
        await file.writeAsBytes(map.toBytes(), flush: true);
        return map;
      } catch (e) {
        debugPrint('Sin mapa de vibración para ${song.title}: $e');
        return null;
      } finally {
        _pending.remove(song.id);
        if (song.id == currentSong?.id) _syncVibration();
      }
    });
  }

  // ------------------------------------------------------------------
  // Vibración sincronizada con la música
  // ------------------------------------------------------------------

  bool get _shouldVibrate {
    final s = currentSong;
    return _foreground &&
        _settings.musicVibration &&
        _settings.intensity > 0 &&
        _vibrator.hasVibrator &&
        _player.playing &&
        _player.processingState == ProcessingState.ready &&
        s != null &&
        _maps.containsKey(s.id);
  }

  void _syncVibration() {
    _vibeTimer?.cancel();
    if (!_shouldVibrate) {
      if (_vibrating) {
        _vibrating = false;
        _native.stopVibration().catchError((_) {});
      }
      return;
    }
    final map = _maps[currentSong!.id]!;
    final w = WaveformBuilder.build(
      map,
      positionMs: _player.position.inMilliseconds,
      delayMs: _settings.bluetoothDelayMs,
      intensity: _settings.intensity,
      windowMs: _windowMs,
      amplitudeControl: _vibrator.hasAmplitudeControl,
    );
    _vibrating = true;
    _native.vibrate(w).catchError((_) {});
    _vibeTimer = Timer(_refreshEvery, _syncVibration);
  }

  // ------------------------------------------------------------------
  // Reloj de la pantalla y ciclo de vida
  // ------------------------------------------------------------------

  void _syncUiTimer() {
    final want = _foreground;
    if (want && _uiTimer == null) {
      var ticks = 0;
      _uiTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
        if (_player.playing) _position.value = _player.position;
        // Cada segundo se lee el volumen por si se usaron los botones físicos.
        if (++ticks % 30 == 0) _refreshVolume();
      });
    } else if (!want) {
      _uiTimer?.cancel();
      _uiTimer = null;
    }
  }

  Future<void> _refreshVolume() async {
    try {
      final v = await _native.getVolume();
      if ((v - _volume).abs() > 0.001) {
        _volume = v;
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Por ahora solo vibra con la app en pantalla (vibrar sobre otras
    // apps queda para una versión futura). La música sí sigue sonando.
    _foreground = state == AppLifecycleState.resumed;
    _position.value = _player.position;
    _syncUiTimer();
    _syncVibration();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subs) {
      s.cancel();
    }
    _uiTimer?.cancel();
    _vibeTimer?.cancel();
    _native.stopVibration().catchError((_) {});
    _player.dispose();
    _position.dispose();
    super.dispose();
  }
}
