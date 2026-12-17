import 'package:material_ui/material_ui.dart';

import '../player/music_player.dart';

/// Hace llegar el reproductor a todas las pantallas.
class PlayerScope extends InheritedNotifier<MusicPlayer> {
  const PlayerScope({
    super.key,
    required MusicPlayer player,
    required super.child,
  }) : super(notifier: player);

  /// Reproductor y redibujo cuando cambie.
  static MusicPlayer of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayerScope>()!.notifier!;

  /// Reproductor sin redibujar (para botones y acciones).
  static MusicPlayer read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlayerScope>()!.notifier!;
}

/// Ejecuta [action] con una vibración corta antes (botones que vibran).
VoidCallback vibeTap(BuildContext context, VoidCallback action) => () {
  PlayerScope.read(context).tapFeedback();
  action();
};

String formatTime(Duration d) {
  if (d.isNegative) return '00:00';
  final s = d.inSeconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}
