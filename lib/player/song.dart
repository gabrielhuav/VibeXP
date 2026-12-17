/// Una canción guardada en la biblioteca.
class Song {
  const Song({
    required this.id,
    required this.source,
    required this.title,
    required this.artist,
  });

  /// Identificador interno (también nombra el archivo del mapa de vibración).
  final String id;

  /// Dirección del archivo: `content://...` (elegido del teléfono) o ruta.
  final String source;
  final String title;
  final String artist;

  Map<String, Object?> toJson() => {
    'id': id,
    'source': source,
    'title': title,
    'artist': artist,
  };

  static Song? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], source = json['source'];
    if (id is! String || source is! String) return null;
    return Song(
      id: id,
      source: source,
      title: (json['title'] as String?) ?? 'Pista',
      artist: (json['artist'] as String?) ?? 'Memoria del Teléfono',
    );
  }
}
