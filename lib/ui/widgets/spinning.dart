import 'package:material_ui/material_ui.dart';

/// Gira a su hijo sin parar mientras [spinning] sea verdadero.
/// [period] es lo que tarda una vuelta completa.
class Spinning extends StatefulWidget {
  const Spinning({
    super.key,
    required this.spinning,
    required this.period,
    required this.child,
  });

  final bool spinning;
  final Duration period;
  final Widget child;

  @override
  State<Spinning> createState() => _SpinningState();
}

class _SpinningState extends State<Spinning>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _c.repeat();
  }

  @override
  void didUpdateWidget(Spinning old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.spinning && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _c, child: widget.child);
}
