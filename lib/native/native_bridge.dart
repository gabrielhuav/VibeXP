import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../audio/waveform_builder.dart';

/// Datos de la app que vienen de app_identity.properties (vía Android).
class AppInfo {
  const AppInfo({
    required this.name,
    required this.packageName,
    required this.version,
  });

  final String name;
  final String packageName;
  final String version;
}

class VibratorInfo {
  const VibratorInfo({
    required this.hasVibrator,
    required this.hasAmplitudeControl,
  });

  final bool hasVibrator;
  final bool hasAmplitudeControl;
}

class SongTags {
  const SongTags({this.title, this.artist, this.durationMs, this.fileName});

  final String? title;
  final String? artist;
  final int? durationMs;
  final String? fileName;
}

class DecodedAudio {
  const DecodedAudio(this.sampleRate, this.samples);

  final double sampleRate;
  final Float32List samples;
}

/// Puente con el código Kotlin (MainActivity.kt).
class NativeBridge {
  const NativeBridge();

  static const _channel = MethodChannel('vibexp/native');

  Future<AppInfo> appInfo() async {
    final m = await _channel.invokeMapMethod<String, Object?>('appInfo');
    return AppInfo(
      name: (m?['name'] as String?) ?? 'Reproductor',
      packageName: (m?['packageName'] as String?) ?? '',
      version: (m?['version'] as String?) ?? '',
    );
  }

  Future<VibratorInfo> vibratorInfo() async {
    final m = await _channel.invokeMapMethod<String, Object?>('vibratorInfo');
    return VibratorInfo(
      hasVibrator: (m?['hasVibrator'] as bool?) ?? false,
      hasAmplitudeControl: (m?['hasAmplitudeControl'] as bool?) ?? false,
    );
  }

  /// Volumen multimedia del teléfono (0.0 a 1.0).
  Future<double> getVolume() async =>
      (await _channel.invokeMethod<double>('getVolume')) ?? 1.0;

  Future<void> setVolume(double value) =>
      _channel.invokeMethod('setVolume', {'value': value});

  Future<void> vibrate(Waveform w) => _channel.invokeMethod('vibrate', {
    'timings': Int32List.fromList(w.timings),
    'amplitudes': Int32List.fromList(w.amplitudes),
  });

  Future<void> stopVibration() => _channel.invokeMethod('stopVibration');

  Future<void> tap(double intensity) =>
      _channel.invokeMethod('tap', {'intensity': intensity});

  Future<SongTags> readTags(String source) async {
    final m = await _channel.invokeMapMethod<String, Object?>('readTags', {
      'source': source,
    });
    String? clean(Object? v) {
      final s = (v as String?)?.trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return SongTags(
      title: clean(m?['title']),
      artist: clean(m?['artist']),
      durationMs: (m?['durationMs'] as num?)?.toInt(),
      fileName: clean(m?['fileName']),
    );
  }

  /// Decodifica la canción a mono, ~[targetRate] muestras/s, sin agudos.
  Future<DecodedAudio> decodeForBass(
    String source, {
    int targetRate = 2000,
  }) async {
    final m = await _channel.invokeMapMethod<String, Object?>('decodeForBass', {
      'source': source,
      'targetRate': targetRate,
    });
    return DecodedAudio(
      (m!['sampleRate'] as num).toDouble(),
      m['samples'] as Float32List,
    );
  }
}
