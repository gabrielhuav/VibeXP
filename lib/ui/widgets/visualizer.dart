import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../player_scope.dart';

/// Barras de ecualizador. Como en el original se mueven cada [period], pero
/// aquí siguen los graves reales de la canción (el mismo mapa que hace
/// vibrar el teléfono). Si no hay mapa, se mueven al azar como el original.
class Visualizer extends StatefulWidget {
  const Visualizer({
    super.key,
    required this.bars,
    required this.minHeight,
    required this.maxHeight,
    required this.color,
    required this.period,
    this.barWidth,
    this.spacing = 6,
    this.radius = 4,
  });

  final int bars;
  final double minHeight;
  final double maxHeight;
  final Color color;
  final Duration period;

  /// Ancho fijo; si es null, las barras se reparten el espacio.
  final double? barWidth;
  final double spacing;
  final double radius;

  @override
  State<Visualizer> createState() => _VisualizerState();
}

class _VisualizerState extends State<Visualizer> {
  final _rand = math.Random();
  late List<double> _heights = List.filled(widget.bars, 5);
  Timer? _timer;
  bool _playing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final playing = PlayerScope.of(context).isPlaying;
    if (playing != _playing) {
      _playing = playing;
      _timer?.cancel();
      if (playing) {
        _tick();
        _timer = Timer.periodic(widget.period, (_) => _tick());
      } else {
        setState(() => _heights = List.filled(widget.bars, 5));
      }
    }
  }

  void _tick() {
    if (!mounted) return;
    final player = PlayerScope.read(context);
    final bass = player.bassLevelAt(player.position.value);
    final lo = widget.minHeight, hi = widget.maxHeight;
    setState(() {
      _heights = List.generate(widget.bars, (i) {
        final r = _rand.nextDouble();
        if (bass == null) return lo + (hi - lo) * r;
        // Las barras de la izquierda (graves) siguen más al mapa.
        final weight = 1 - i / (widget.bars * 1.3);
        final v = (0.25 * r + 0.9 * bass * weight + 0.1 * r * bass).clamp(
          0.0,
          1.0,
        );
        return lo + (hi - lo) * v;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = _playing
        ? widget.period
        : const Duration(milliseconds: 500);
    final radius = Radius.circular(widget.radius);
    final children = <Widget>[];
    for (var i = 0; i < widget.bars; i++) {
      if (i > 0) children.add(SizedBox(width: widget.spacing));
      final bar = AnimatedContainer(
        duration: duration,
        curve: Curves.linear,
        width: widget.barWidth,
        height: _heights[i],
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.only(topLeft: radius, topRight: radius),
        ),
      );
      children.add(widget.barWidth == null ? Expanded(child: bar) : bar);
    }
    return SizedBox(
      height: widget.maxHeight,
      child: Row(
        mainAxisSize: widget.barWidth == null
            ? MainAxisSize.max
            : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: children,
      ),
    );
  }
}
