import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../player_scope.dart';
import '../sheets.dart';
import '../widgets/cassette.dart';
import '../widgets/retro_toast.dart';
import '../widgets/seek_row.dart';
import '../widgets/swipe_scroll.dart';
import '../widgets/visualizer.dart';

enum _PhoneView { album, cassette, visualizer }

// Colores del modo celular del original.
const _black = Color(0xFF050505);
const _red = Color(0xFFCC0000);
const _redBright = Color(0xFFFF3333);
const _redDark = Color(0xFF660000);
const _gray = Color(0xFFAAAAAA);
const _lcd = Color(0xFF1A0000);
const _glossyRed = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [_redBright, _red, _redDark],
);
const _mono = 'monospace';

/// Modo "Celular Clásico": recreación en Flutter del diseño original
/// (pantalla roja, cassette con engranajes, teclas Options/Back).
class PhoneModeScreen extends StatefulWidget {
  const PhoneModeScreen({super.key});

  @override
  State<PhoneModeScreen> createState() => _PhoneModeScreenState();
}

class _PhoneModeScreenState extends State<PhoneModeScreen> {
  _PhoneView _view = _PhoneView.album;
  bool _menu = false;

  void _nextView() => setState(
    () =>
        _view = _PhoneView.values[(_view.index + 1) % _PhoneView.values.length],
  );

  void _previousView() => setState(
    () => _view =
        _PhoneView.values[(_view.index - 1 + _PhoneView.values.length) %
            _PhoneView.values.length],
  );

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return ColoredBox(
      color: _black,
      child: Stack(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                // El resto de la pantalla mide ~470; la pantalla LCD toma lo que
                // sobre (mínimo 260). En teléfonos chicos todo se desplaza.
                final lcdHeight = math.max(260.0, c.maxHeight - 470);
                return SwipeDownScroll(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      const _Dots(8),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: lcdHeight,
                        child: _Lcd(
                          view: _view,
                          onTap: vibeTap(context, _nextView),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '👆 Toca la pantalla para cambiar animación',
                        style: TextStyle(color: _gray, fontSize: 11),
                      ),
                      const SizedBox(height: 15),
                      _SoftKeys(
                        brand: player.appName.toUpperCase(),
                        onOptions: vibeTap(
                          context,
                          () => setState(() => _menu = true),
                        ),
                        onBack: vibeTap(context, _previousView),
                      ),
                      const SizedBox(height: 15),
                      const _Controls(),
                      const SizedBox(height: 15),
                      const _Volume(),
                      const SizedBox(height: 15),
                      _WideButton(
                        text: '📁 CARGAR MÚSICA DEL DISPOSITIVO',
                        color: const Color(0xFF1A1A1A),
                        border: const Color(0xFF444444),
                        fontSize: 12,
                        onTap: vibeTap(context, () => loadMusic(context)),
                      ),
                      const SizedBox(height: 15),
                      _WideButton(
                        text: '🎨 CAMBIAR MODO',
                        color: const Color(0xFF222222),
                        fontSize: 14,
                        onTap: vibeTap(context, () => openModes(context)),
                      ),
                      const SizedBox(height: 10),
                      const _Dots(12),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_menu) _menuOverlay(context),
        ],
      ),
    );
  }

  Widget _menuOverlay(BuildContext context) {
    void close() => setState(() => _menu = false);
    Widget item(String text, VoidCallback onTap) => Column(
      children: [
        InkWell(
          onTap: vibeTap(context, onTap),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ),
        ),
        const Divider(color: Color(0xFF444444), height: 1),
      ],
    );
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.95),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MENU',
                  style: TextStyle(
                    color: _redBright,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    fontFamily: _mono,
                  ),
                ),
                const SizedBox(height: 20),
                item('🎵 Pistas', () {
                  close();
                  openLibrary(context);
                }),
                item('📳 Vibración', () {
                  close();
                  openVibration(context);
                }),
                item('ℹ️ Acerca de', () {
                  close();
                  openAbout(context);
                }),
                item('❌ Cerrar Menú', close),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        Container(
          width: 6,
          height: 12,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF222222),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
    ],
  );
}

class _Lcd extends StatelessWidget {
  const _Lcd({required this.view, required this.onTap});

  final _PhoneView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _red, width: 4),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_lcd, Colors.black],
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  ' 🔋',
                  style: TextStyle(
                    color: _redBright,
                    fontSize: 12,
                    fontFamily: _mono,
                  ),
                ),
                Text(
                  'MUSIC',
                  style: TextStyle(
                    color: _redBright,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                _Clock(),
              ],
            ),
            Expanded(
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: switch (view) {
                    _PhoneView.album => const _Album(key: ValueKey('album')),
                    _PhoneView.cassette => FittedBox(
                      key: const ValueKey('cassette'),
                      fit: BoxFit.scaleDown,
                      child: Cassette(
                        playing: player.isPlaying,
                        accent: _redBright,
                      ),
                    ),
                    _PhoneView.visualizer => const Visualizer(
                      key: ValueKey('visualizer'),
                      bars: 12,
                      minHeight: 10,
                      maxHeight: 100,
                      barWidth: 12,
                      color: _redBright,
                      period: Duration(milliseconds: 200),
                    ),
                  },
                ),
              ),
            ),
            Text(
              player.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              player.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _gray, fontSize: 14),
            ),
            const SizedBox(height: 5),
            const SeekRow(
              timeStyle: TextStyle(
                color: _redBright,
                fontSize: 12,
                fontFamily: _mono,
              ),
              thumbColor: Colors.white,
              activeColor: _redBright,
              inactiveColor: _redDark,
              sliderHeight: 24,
            ),
          ],
        ),
      ),
    );
  }
}

/// Hora del teléfono (el original mostraba 00:00 fijo).
class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _t = Timer.periodic(
    const Duration(seconds: 10),
    (_) => setState(() {}),
  );

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return Text(
      '${two(now.hour)}:${two(now.minute)}',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontFamily: _mono,
      ),
    );
  }
}

class _Album extends StatelessWidget {
  const _Album({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 140,
    height: 140,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFF111111),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: _redDark, width: 2),
    ),
    child: const Text('💿', style: TextStyle(fontSize: 70)),
  );
}

class _SoftKeys extends StatelessWidget {
  const _SoftKeys({
    required this.brand,
    required this.onOptions,
    required this.onBack,
  });

  final String brand;
  final VoidCallback onOptions;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    const key = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.bold,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: onOptions,
            child: const Text('Options', style: key),
          ),
          Text(
            brand,
            style: TextStyle(
              color: _gray.withValues(alpha: 0.4),
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          GestureDetector(
            onTap: onBack,
            child: const Text('Back', style: key),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    Widget round(String icon, bool on, VoidCallback onTap) => GestureDetector(
      onTap: vibeTap(context, onTap),
      child: Container(
        width: 45,
        height: 45,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? _redDark : Colors.black,
          border: Border.all(color: on ? _redBright : const Color(0xFF444444)),
        ),
        child: Text(icon, style: const TextStyle(fontSize: 18)),
      ),
    );

    Widget glossy(
      String icon,
      double w,
      double h,
      double font,
      VoidCallback onTap, {
      bool big = false,
    }) => GestureDetector(
      onTap: vibeTap(context, onTap),
      child: Container(
        width: w,
        height: h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: _glossyRed,
          borderRadius: BorderRadius.circular(h / 2),
          border: Border.all(
            color: const Color(0xFFFF6666).withValues(alpha: big ? 0.4 : 0.5),
            width: big ? 2 : 1,
          ),
          boxShadow: big
              ? const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          icon,
          style: TextStyle(color: Colors.white, fontSize: font),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          round(player.isRepeatOne ? '🔂' : '🔁', player.isRepeatOne, () async {
            await player.toggleRepeat();
            if (context.mounted) {
              showRetroToast(
                context,
                player.isRepeatOne
                    ? 'Repetir esta canción'
                    : 'Repetición apagada',
              );
            }
          }),
          glossy('⏮', 55, 50, 18, player.previous),
          glossy(
            player.isPlaying ? '⏸' : '▶',
            80,
            60,
            30,
            player.togglePlay,
            big: true,
          ),
          glossy('⏭', 55, 50, 18, player.next),
          round('🔀', player.isShuffle, () async {
            await player.toggleShuffle();
            if (context.mounted) {
              showRetroToast(
                context,
                player.isShuffle
                    ? 'Modo aleatorio encendido'
                    : 'Modo aleatorio apagado',
              );
            }
          }),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Text('🔈', style: TextStyle(color: _gray, fontSize: 18)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: RetroSlider(
                value: player.volume,
                onChanged: player.setVolume,
                thumbColor: Colors.white,
                activeColor: _redBright,
                inactiveColor: _redDark,
              ),
            ),
          ),
          const Text('🔊', style: TextStyle(color: _gray, fontSize: 18)),
        ],
      ),
    );
  }
}

class _WideButton extends StatelessWidget {
  const _WideButton({
    required this.text,
    required this.color,
    required this.fontSize,
    required this.onTap,
    this.border,
  });

  final String text;
  final Color color;
  final Color? border;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 55,
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: border == null ? BorderSide.none : BorderSide(color: border!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: fontSize,
            ),
          ),
        ),
      ),
    ),
  );
}
