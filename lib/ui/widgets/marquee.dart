import 'package:material_ui/material_ui.dart';

/// Texto que corre de derecha a izquierda sin fin (como el título del
/// modo PC del original). [velocity] en puntos por segundo.
class Marquee extends StatefulWidget {
  const Marquee({
    super.key,
    required this.text,
    required this.style,
    this.velocity = 30,
    this.gap = '          •          ',
  });

  final String text;
  final TextStyle style;
  final double velocity;
  final String gap;

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  double _loopWidth = 1;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _setup(double loopWidth) {
    if ((loopWidth - _loopWidth).abs() < 0.5 && _c.isAnimating) return;
    _loopWidth = loopWidth;
    _c.duration = Duration(
      milliseconds: (loopWidth / widget.velocity * 1000).round().clamp(
        1,
        1 << 30,
      ),
    );
    _c.repeat();
  }

  @override
  Widget build(BuildContext context) {
    final unit = '${widget.text}${widget.gap}';
    final painter = TextPainter(
      text: TextSpan(text: unit, style: widget.style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final loopWidth = painter.width;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _setup(loopWidth);
    });
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copies = (constraints.maxWidth / loopWidth).ceil() + 2;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Transform.translate(
              offset: Offset(-_c.value * loopWidth, 0),
              child: child,
            ),
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: double.infinity,
              child: Text(
                unit * copies,
                style: widget.style,
                maxLines: 1,
                softWrap: false,
              ),
            ),
          );
        },
      ),
    );
  }
}
