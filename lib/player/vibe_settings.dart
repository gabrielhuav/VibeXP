/// Ajustes de vibración que elige la persona.
class VibeSettings {
  const VibeSettings({
    this.musicVibration = true,
    this.intensity = 0.8,
    this.bluetoothDelayMs = 0,
    this.buttonVibration = true,
  });

  /// Vibrar con los graves de la canción.
  final bool musicVibration;

  /// Fuerza de la vibración, de 0.0 a 1.0.
  final double intensity;

  /// Desfase para audífonos Bluetooth (ms). Positivo = vibra más tarde.
  final int bluetoothDelayMs;

  /// Vibrar al tocar los botones.
  final bool buttonVibration;

  static const minDelayMs = -200;
  static const maxDelayMs = 500;

  VibeSettings copyWith({
    bool? musicVibration,
    double? intensity,
    int? bluetoothDelayMs,
    bool? buttonVibration,
  }) => VibeSettings(
    musicVibration: musicVibration ?? this.musicVibration,
    intensity: (intensity ?? this.intensity).clamp(0.0, 1.0),
    bluetoothDelayMs: (bluetoothDelayMs ?? this.bluetoothDelayMs).clamp(
      minDelayMs,
      maxDelayMs,
    ),
    buttonVibration: buttonVibration ?? this.buttonVibration,
  );

  Map<String, Object?> toJson() => {
    'musicVibration': musicVibration,
    'intensity': intensity,
    'bluetoothDelayMs': bluetoothDelayMs,
    'buttonVibration': buttonVibration,
  };

  static VibeSettings fromJson(Object? json) {
    if (json is! Map) return const VibeSettings();
    const d = VibeSettings();
    return d.copyWith(
      musicVibration: json['musicVibration'] as bool?,
      intensity: (json['intensity'] as num?)?.toDouble(),
      bluetoothDelayMs: (json['bluetoothDelayMs'] as num?)?.toInt(),
      buttonVibration: json['buttonVibration'] as bool?,
    );
  }
}
