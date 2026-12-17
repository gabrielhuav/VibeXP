import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_mode.dart';
import 'song.dart';
import 'vibe_settings.dart';

/// Guarda en el teléfono la biblioteca, el modo y los ajustes.
class LibraryStore {
  LibraryStore(this._prefs);

  static Future<LibraryStore> open() async =>
      LibraryStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const _songsKey = 'songs';
  static const _settingsKey = 'vibe_settings';
  static const _modeKey = 'mode';
  static const _lastIndexKey = 'last_index';

  List<Song> loadSongs() {
    final raw = _prefs.getString(_songsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map(Song.fromJson).whereType<Song>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSongs(List<Song> songs) => _prefs.setString(
    _songsKey,
    jsonEncode(songs.map((s) => s.toJson()).toList()),
  );

  VibeSettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const VibeSettings();
    try {
      return VibeSettings.fromJson(jsonDecode(raw));
    } catch (_) {
      return const VibeSettings();
    }
  }

  Future<void> saveSettings(VibeSettings s) =>
      _prefs.setString(_settingsKey, jsonEncode(s.toJson()));

  AppMode loadMode() => AppMode.byName(_prefs.getString(_modeKey));

  Future<void> saveMode(AppMode m) => _prefs.setString(_modeKey, m.name);

  int loadLastIndex() => _prefs.getInt(_lastIndexKey) ?? 0;

  Future<void> saveLastIndex(int i) => _prefs.setInt(_lastIndexKey, i);
}
