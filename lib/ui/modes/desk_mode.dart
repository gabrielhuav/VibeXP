import 'package:material_ui/material_ui.dart';

import '../player_scope.dart';
import '../sheets.dart';
import '../widgets/cassette.dart';
import '../widgets/marquee.dart';
import '../widgets/retro_toast.dart';
import '../widgets/seek_row.dart';
import '../widgets/spinning.dart';
import '../widgets/swipe_scroll.dart';
import '../widgets/visualizer.dart';

enum _DeskView { disc, cassette, visualizer }

// Colores del modo PC del original.
const _background = Color(0xFF263238);
const _navy = Color(0xFF1A237E);
const _nostalgiaBlue = Color(0xFF3864A6);
const _electricBlue = Color(0xFF4FC3F7);
const _silver = Color(0xFFB0BEC5);
const _metalLight = Color(0xFFECEFF1);
const _metalDark = Color(0xFF78909C);
const _screenBg = Color(0xFF000511);
const _screenBorder = Color(0xFF5D7BAA);
const _mono = 'monospace';

/// Modo "Reproductor Clásico de PC": recreación del diseño original
/// (chasis plateado, pantalla azul con disco, cassette o barras).
class DeskModeScreen extends StatefulWidget {
  const DeskModeScreen({super.key});

  @override
  State<DeskModeScreen> createState() => _DeskModeScreenState();
}

class _DeskModeScreenState extends State<DeskModeScreen> {
  _DeskView _view = _DeskView.disc;

  void _nextView() => setState(
    () => _view = _DeskView.values[(_view.index + 1) % _DeskView.values.length],
  );

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return ColoredBox(
      color: _background,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            return SwipeDownScroll(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                // Como en el original, el chasis queda pegado abajo.
                constraints: BoxConstraints(minHeight: c.maxHeight - 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _Chassis(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Reproductor Clásico',
                                style: TextStyle(
                                  color: _navy,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'v${player.appVersion}',
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _Screen(
                          view: _view,
                          onTap: vibeTap(context, _nextView),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '👆 Toca la pantalla para cambiar animación',
                          style: TextStyle(
                            color: _navy.withValues(alpha: 0.7),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _TitleMarquee(
                          text: '${player.title} - ${player.artist}',
                        ),
                        const SizedBox(height: 10),
                        const SeekRow(
                          timeStyle: TextStyle(
                            color: _navy,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontFamily: _mono,
                          ),
                          thumbColor: Colors.white,
                          activeColor: _nostalgiaBlue,
                          inactiveColor: Color(0x4D000000),
                        ),
                        const _Controls(),
                        const _Volume(),
                        const SizedBox(height: 15),
                        _LoadButton(
                          onTap: vibeTap(context, () => loadMusic(context)),
                        ),
                        const SizedBox(height: 10),
                        _ModeButton(
                          onTap: vibeTap(context, () => openModes(context)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Chassis extends StatelessWidget {
  const _Chassis({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_metalLight, _silver, _metalDark],
      ),
      boxShadow: const [
        BoxShadow(color: Colors.black54, blurRadius: 15, offset: Offset(0, 6)),
      ],
    ),
    child: Column(children: children),
  );
}

class _Screen extends StatelessWidget {
  const _Screen({required this.view, required this.onTap});

  final _DeskView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final playing = PlayerScope.of(context).isPlaying;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 210,
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _screenBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _screenBorder, width: 3),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Center(
            key: ValueKey(view),
            child: switch (view) {
              _DeskView.disc => Disc(playing: playing),
              _DeskView.cassette => FittedBox(
                fit: BoxFit.scaleDown,
                child: Cassette(
                  playing: playing,
                  accent: _electricBlue,
                  width: 240,
                  height: 130,
                  innerWidth: 200,
                  innerHeight: 75,
                  windowWidth: 80,
                  windowHeight: 30,
                  gearInset: 30,
                  innerColor: const Color(0xFF1A1A1A),
                  outerBorderAlpha: 0.3,
                  innerBorderAlpha: 0.5,
                  gearAlpha: 0.7,
                ),
              ),
              _DeskView.visualizer => Container(
                height: 100,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.bottomCenter,
                child: const Visualizer(
                  bars: 20,
                  minHeight: 10,
                  maxHeight: 60,
                  spacing: 2,
                  radius: 2,
                  color: _electricBlue,
                  period: Duration(milliseconds: 150),
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// Disco plateado que gira al reproducir (3° cada 16 ms en el original).
class Disc extends StatelessWidget {
  const Disc({super.key, required this.playing});

  final bool playing;

  @override
  Widget build(BuildContext context) {
    return Spinning(
      spinning: playing,
      period: const Duration(milliseconds: 1920),
      child: Container(
        width: 150,
        height: 150,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [
              Color(0xFFCFD8DC),
              Color(0xFF90A4AE),
              Color(0xFFECEFF1),
              Color(0xFF78909C),
              Color(0xFFCFD8DC),
              Color(0xFFECEFF1),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
        ),
        child: Container(
          width: 138,
          height: 138,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                Colors.transparent,
                const Color(0xFFB2DFDB).withValues(alpha: 0.2),
                const Color(0xFFE1BEE7).withValues(alpha: 0.2),
                const Color(0xFFB3E5FC).withValues(alpha: 0.2),
                Colors.transparent,
              ],
            ),
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.15),
              width: 0.5,
            ),
          ),
          child: Container(
            width: 45,
            height: 45,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.15),
              border: Border.all(
                color: const Color(0xFF90A4AE).withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _screenBg,
                border: Border.all(color: Colors.black),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleMarquee extends StatelessWidget {
  const _TitleMarquee({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: 35,
    width: double.infinity,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: _metalDark),
    ),
    child: Marquee(
      key: ValueKey(text),
      text: text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        fontFamily: _mono,
      ),
    ),
  );
}

/// Botón redondo metálico del original.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.text,
    required this.background,
    required this.textColor,
    required this.size,
    required this.onTap,
  });

  final String text;
  final Color background;
  final Color textColor;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: vibeTap(context, onTap),
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background,
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3)],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.3),
            Colors.black.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _RoundButton(
            text: player.isRepeatOne ? '🔂' : '🔁',
            background: player.isRepeatOne ? _nostalgiaBlue : _silver,
            textColor: Colors.white,
            size: 40,
            onTap: () async {
              await player.toggleRepeat();
              if (context.mounted) {
                showRetroToast(
                  context,
                  player.isRepeatOne
                      ? 'Repetir esta canción'
                      : 'Repetición apagada',
                );
              }
            },
          ),
          const SizedBox(width: 10),
          _RoundButton(
            text: '⏮',
            background: _silver,
            textColor: _nostalgiaBlue,
            size: 45,
            onTap: player.previous,
          ),
          const SizedBox(width: 15),
          GestureDetector(
            onTap: vibeTap(context, player.togglePlay),
            child: Container(
              width: 70,
              height: 70,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Colors.white, _nostalgiaBlue],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 5),
                ],
              ),
              child: Text(
                player.isPlaying ? '⏸' : '▶',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 5)],
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          _RoundButton(
            text: '⏭',
            background: _silver,
            textColor: _nostalgiaBlue,
            size: 45,
            onTap: player.next,
          ),
          const SizedBox(width: 10),
          _RoundButton(
            text: '🔀',
            background: player.isShuffle ? _nostalgiaBlue : _silver,
            textColor: Colors.white,
            size: 40,
            onTap: () async {
              await player.toggleShuffle();
              if (context.mounted) {
                showRetroToast(
                  context,
                  player.isShuffle
                      ? 'Modo aleatorio encendido'
                      : 'Modo aleatorio apagado',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _Volume extends StatelessWidget {
  const _Volume();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          const Text('🔈', style: TextStyle(color: _navy, fontSize: 16)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: RetroSlider(
                value: player.volume,
                onChanged: player.setVolume,
                thumbColor: _silver,
                activeColor: _nostalgiaBlue,
                inactiveColor: Colors.black.withValues(alpha: 0.3),
              ),
            ),
          ),
          const Text('🔊', style: TextStyle(color: _navy, fontSize: 16)),
        ],
      ),
    );
  }
}

class _LoadButton extends StatelessWidget {
  const _LoadButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: SizedBox(
      width: double.infinity,
      height: 40,
      child: Material(
        color: _silver,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _metalDark),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Center(
            child: Text(
              '📁 CARGAR MÚSICA DEL DISPOSITIVO',
              style: TextStyle(
                color: _navy,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: SizedBox(
      width: double.infinity,
      height: 45,
      child: Material(
        color: _nostalgiaBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Center(
            child: Text(
              '🎨 CAMBIAR MODO',
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
