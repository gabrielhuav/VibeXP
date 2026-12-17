import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../player/app_mode.dart';
import '../player/music_player.dart';
import '../player/vibe_settings.dart';
import 'credits.dart';
import 'player_scope.dart';
import 'widgets/retro_toast.dart';

const _accent = Color(0xFF4FC3F7);

Future<void> _sheet(
  BuildContext context,
  WidgetBuilder builder, {
  Color color = const Color(0xFF1E1E1E),
  Color? scrim,
}) {
  final player = PlayerScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: color,
    barrierColor: scrim,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => PlayerScope(
      player: player,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: SafeArea(child: Builder(builder: builder)),
      ),
    ),
  );
}

/// 📁 Cargar música del dispositivo (selector de archivos del teléfono).
Future<void> loadMusic(BuildContext context) async {
  final player = PlayerScope.read(context);
  try {
    final n = await player.pickAndAddSongs();
    if (!context.mounted || n == 0) return;
    showRetroToast(
      context,
      n == 1 ? 'Se agregó 1 canción' : 'Se agregaron $n canciones',
    );
  } catch (e) {
    if (context.mounted) showRetroToast(context, 'No se pudo abrir la música');
  }
}

// ---------------------------------------------------------------------------
// 🎵 Mi Biblioteca (igual al original + mantener presionado para quitar)
// ---------------------------------------------------------------------------

Future<void> openLibrary(BuildContext context) => _sheet(
  context,
  (_) => const _LibrarySheet(),
  color: const Color(0xFF121212),
  scrim: Colors.black.withValues(alpha: 0.6),
);

class _LibrarySheet extends StatelessWidget {
  const _LibrarySheet();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final songs = player.songs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 15),
            child: Text(
              '🎵 Mi Biblioteca',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          if (songs.isEmpty)
            const SizedBox(
              height: 200,
              child: Center(
                child: Text(
                  'No hay canciones cargadas.\nUsa el botón de la carpeta para añadir música.',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ),
            )
          else ...[
            const Text(
              'Mantén presionada una canción para quitarla.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: songs.length,
                separatorBuilder: (_, _) =>
                    const Divider(color: Color(0xFF222222), height: 8),
                itemBuilder: (context, i) {
                  final song = songs[i];
                  final current = player.currentIndex == i;
                  return InkWell(
                    onTap: vibeTap(context, () {
                      player.playAt(i);
                      Navigator.pop(context);
                    }),
                    onLongPress: () => _confirmRemove(context, player, i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 5,
                      ),
                      child: Row(
                        children: [
                          Text(
                            current ? '▶ ' : '🎵 ',
                            style: TextStyle(
                              fontSize: 18,
                              color: current ? _accent : Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: current
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: current ? _accent : Colors.white,
                                  ),
                                ),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    MusicPlayer player,
    int index,
  ) async {
    player.tapFeedback();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          '¿Quitar de la biblioteca?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          '"${player.songs[index].title}" se quita de la lista. '
          'El archivo sigue en tu teléfono.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok == true) await player.removeSong(index);
  }
}

// ---------------------------------------------------------------------------
// 🎨 Seleccionar Modo (igual al original)
// ---------------------------------------------------------------------------

Future<void> openModes(BuildContext context) =>
    _sheet(context, (_) => const _ModesSheet());

class _ModesSheet extends StatelessWidget {
  const _ModesSheet();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Text(
              ' Seleccionar Modo',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          for (final m in AppMode.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Material(
                color: m == player.mode
                    ? _accent.withValues(alpha: 0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: vibeTap(context, () {
                    player.setMode(m);
                    Navigator.pop(context);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Text(m.icon, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            m.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: m == player.mode
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: m == player.mode
                                  ? _accent
                                  : const Color(0xFFCCCCCC),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Nuevo: acceso a ajustes desde cualquier modo.
          const Divider(color: Color(0xFF333333), height: 24),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: vibeTap(context, () => openVibration(context)),
                  child: const Text(
                    '📳 Vibración',
                    style: TextStyle(color: Color(0xFFCCCCCC)),
                  ),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: vibeTap(context, () => openAbout(context)),
                  child: const Text(
                    'ℹ️ Acerca de',
                    style: TextStyle(color: Color(0xFFCCCCCC)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 📳 Vibración (nuevo)
// ---------------------------------------------------------------------------

Future<void> openVibration(BuildContext context) =>
    _sheet(context, (_) => const _VibrationSheet());

class _VibrationSheet extends StatelessWidget {
  const _VibrationSheet();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final s = player.settings;
    final v = player.vibrator;
    const label = TextStyle(fontSize: 16);
    const hint = TextStyle(fontSize: 12, color: Colors.grey);

    void update(VibeSettings n) => player.updateSettings(n);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📳 Vibración',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Antes de sonar, cada canción se analiza para encontrar sus graves '
            '(20 a 150 Hz). Así el teléfono vibra al mismo tiempo que la música.',
            style: hint,
          ),
          if (!v.hasVibrator)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Este teléfono no tiene motor de vibración.',
                style: TextStyle(color: Colors.orangeAccent),
              ),
            )
          else if (!v.hasAmplitudeControl)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Tu teléfono solo vibra prendido o apagado (sin fuerza variable). '
                'La intensidad cambia qué tan seguido vibra.',
                style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
              ),
            ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: _accent,
            title: const Text('Vibrar con la música', style: label),
            value: s.musicVibration,
            onChanged: (on) {
              player.tapFeedback();
              update(s.copyWith(musicVibration: on));
            },
          ),
          Text('Intensidad: ${(s.intensity * 100).round()} %', style: label),
          Slider(
            value: s.intensity,
            divisions: 20,
            activeColor: _accent,
            onChanged: (x) => update(s.copyWith(intensity: x)),
            onChangeEnd: (_) => player.testVibration(),
          ),
          Text('Desfase Bluetooth: ${s.bluetoothDelayMs} ms', style: label),
          Slider(
            value: s.bluetoothDelayMs.toDouble(),
            min: VibeSettings.minDelayMs.toDouble(),
            max: VibeSettings.maxDelayMs.toDouble(),
            divisions:
                (VibeSettings.maxDelayMs - VibeSettings.minDelayMs) ~/ 10,
            activeColor: _accent,
            onChanged: (x) => update(s.copyWith(bluetoothDelayMs: x.round())),
          ),
          const Text(
            'Con audífonos Bluetooth el sonido llega tarde. Si sientes la '
            'vibración antes que el golpe, súbelo (suele ser 150 a 300 ms). '
            'Con bocina o cable, déjalo en 0.',
            style: hint,
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: _accent,
            title: const Text('Vibrar al tocar botones', style: label),
            value: s.buttonVibration,
            onChanged: (on) {
              update(s.copyWith(buttonVibration: on));
              player.tapFeedback();
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: player.testVibration,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.grey),
              ),
              child: const Text('Probar vibración'),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Si no vibra: revisa en los Ajustes del teléfono que esté activada '
            'la "vibración multimedia" o "vibración al reproducir contenido". '
            'Por ahora solo vibra con la app abierta.',
            style: hint,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ℹ️ Acerca de (créditos)
// ---------------------------------------------------------------------------

Future<void> openAbout(BuildContext context) =>
    _sheet(context, (_) => const _AboutSheet());

class _AboutSheet extends StatelessWidget {
  const _AboutSheet();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    const hint = TextStyle(fontSize: 13, color: Color(0xFFBBBBBB));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ℹ️ ${player.appName}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (player.appVersion.isNotEmpty)
            Text('Versión ${player.appVersion}', style: hint),
          const SizedBox(height: 12),
          const Text(
            'Reproductor de música retro que vibra con los graves de cada canción.',
          ),
          const SizedBox(height: 16),
          const Text(
            'Créditos',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const SelectableText(
            'Diseño e ideas basados en el proyecto "${Credits.originalName}" '
            'de ${Credits.originalAuthor}, publicado con licencia MIT:\n'
            '${Credits.originalUrl}',
            style: hint,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Licencia MIT del proyecto original'),
                  content: const SingleChildScrollView(
                    child: SelectableText(
                      Credits.originalLicense,
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cerrar'),
                    ),
                  ],
                ),
              ),
              child: const Text(
                'Ver licencia del original',
                style: TextStyle(color: _accent),
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: Credits.originalUrl));
              showRetroToast(context, 'Enlace copiado');
            },
            child: const Text(
              'Copiar enlace del original',
              style: TextStyle(color: _accent),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            Credits.copyright,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('Licencia MIT. Hecho con Flutter.', style: hint),
        ],
      ),
    );
  }
}
