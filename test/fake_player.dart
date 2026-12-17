import 'package:flutter/foundation.dart';
import 'package:reproductor_retro/native/native_bridge.dart';
import 'package:reproductor_retro/player/app_mode.dart';
import 'package:reproductor_retro/player/music_player.dart';
import 'package:reproductor_retro/player/song.dart';
import 'package:reproductor_retro/player/vibe_settings.dart';

/// Reproductor de mentira para probar pantallas sin Android.
class FakePlayer extends MusicPlayer {
  FakePlayer({this.mode = AppMode.phone, List<Song>? songs})
    : songs =
          songs ??
          [
            const Song(
              id: '1',
              source: '/m/uno.mp3',
              title: 'Canción Uno',
              artist: 'Banda',
            ),
            const Song(
              id: '2',
              source: '/m/dos.mp3',
              title: 'Canción Dos',
              artist: 'Banda',
            ),
          ];

  final List<String> calls = [];

  @override
  final String appName = 'VibeXP';
  @override
  final String appVersion = '1.0.0';
  @override
  final List<Song> songs;
  @override
  int? currentIndex = 0;
  @override
  Song? get currentSong => currentIndex == null ? null : songs[currentIndex!];
  @override
  String get title => currentSong?.title ?? 'Sin canciones';
  @override
  String get artist => currentSong?.artist ?? 'Carga música del dispositivo';
  @override
  bool isPlaying = false;
  @override
  bool isShuffle = false;
  @override
  bool isRepeatOne = false;
  @override
  double volume = 0.5;
  @override
  Duration duration = const Duration(minutes: 3);
  @override
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  @override
  bool isAnalyzing = false;
  @override
  double? bassLevelAt(Duration position) => 0.5;
  @override
  VibeSettings settings = const VibeSettings();
  @override
  VibratorInfo vibrator = const VibratorInfo(
    hasVibrator: true,
    hasAmplitudeControl: true,
  );
  @override
  AppMode mode;

  void _call(String name) {
    calls.add(name);
    notifyListeners();
  }

  @override
  Future<void> setMode(AppMode m) async {
    mode = m;
    _call('setMode');
  }

  @override
  Future<void> togglePlay() async {
    isPlaying = !isPlaying;
    _call('togglePlay');
  }

  @override
  Future<void> next() async => _call('next');
  @override
  Future<void> previous() async => _call('previous');
  @override
  Future<void> seek(Duration p) async {
    position.value = p;
    _call('seek');
  }

  @override
  Future<void> setVolume(double v) async {
    volume = v;
    _call('setVolume');
  }

  @override
  Future<void> toggleShuffle() async {
    isShuffle = !isShuffle;
    _call('toggleShuffle');
  }

  @override
  Future<void> toggleRepeat() async {
    isRepeatOne = !isRepeatOne;
    _call('toggleRepeat');
  }

  @override
  Future<void> playAt(int index) async {
    currentIndex = index;
    _call('playAt');
  }

  @override
  Future<int> pickAndAddSongs() async {
    _call('pick');
    return 0;
  }

  @override
  Future<void> removeSong(int index) async => _call('remove');
  @override
  Future<void> updateSettings(VibeSettings s) async {
    settings = s;
    _call('updateSettings');
  }

  @override
  void tapFeedback() => calls.add('tap');
  @override
  Future<void> testVibration() async => _call('testVibration');
}
