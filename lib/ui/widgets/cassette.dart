import 'package:material_ui/material_ui.dart';

import 'spinning.dart';

/// Engranaje del cassette: círculo negro con cruz y centro del color acento.
class Gear extends StatelessWidget {
  const Gear({super.key, required this.color, this.size = 30});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.black,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 2, height: size, color: color),
          Container(width: size, height: 2, color: color),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

/// Cassette con dos engranajes que giran al reproducir.
///
/// Las medidas por defecto son las del modo celular del original; el modo PC
/// usa otras (más ancho y acento más tenue).
class Cassette extends StatelessWidget {
  const Cassette({
    super.key,
    required this.playing,
    required this.accent,
    this.width = 220,
    this.height = 130,
    this.innerWidth = 180,
    this.innerHeight = 70,
    this.windowWidth = 90,
    this.windowHeight = 35,
    this.gearInset = 25,
    this.innerColor = const Color(0xFF222222),
    this.outerBorderAlpha = 0.5,
    this.innerBorderAlpha = 1.0,
    this.gearAlpha = 1.0,
  });

  final bool playing;
  final Color accent;
  final double width, height, innerWidth, innerHeight;
  final double windowWidth, windowHeight, gearInset;
  final Color innerColor;
  final double outerBorderAlpha, innerBorderAlpha, gearAlpha;

  @override
  Widget build(BuildContext context) {
    // Original: +4° cada 16 ms → una vuelta cada ~1.44 s.
    const period = Duration(milliseconds: 1440);
    final gearColor = accent.withValues(alpha: gearAlpha);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accent.withValues(alpha: outerBorderAlpha),
          width: 2,
        ),
      ),
      child: Container(
        width: innerWidth,
        height: innerHeight,
        decoration: BoxDecoration(
          color: innerColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accent.withValues(alpha: innerBorderAlpha)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: windowWidth,
              height: windowHeight,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gearInset),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Spinning(
                    spinning: playing,
                    period: period,
                    child: Gear(color: gearColor),
                  ),
                  Spinning(
                    spinning: playing,
                    period: period,
                    child: Gear(color: gearColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
