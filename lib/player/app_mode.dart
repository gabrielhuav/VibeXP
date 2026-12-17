/// Diseños disponibles (como en el reproductor original, sin marcas).
enum AppMode {
  phone('📱', 'Celular Clásico'),
  desk('💽', 'Reproductor Clásico de PC'),
  wheel('🎧', 'Rueda Clásica (Próximamente)'),
  gaming('🕹️', 'Modo Gaming (Próximamente)');

  const AppMode(this.icon, this.title);

  final String icon;
  final String title;

  static AppMode byName(String? name) =>
      AppMode.values.firstWhere((m) => m.name == name, orElse: () => phone);
}
