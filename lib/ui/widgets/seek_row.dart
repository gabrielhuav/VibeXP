import 'package:material_ui/material_ui.dart';

import '../player_scope.dart';

/// Tiempo actual + barra de avance + duración (se puede arrastrar).
class SeekRow extends StatefulWidget {
  const SeekRow({
    super.key,
    required this.timeStyle,
    required this.thumbColor,
    required this.activeColor,
    required this.inactiveColor,
    this.sliderHeight,
    this.sliderPadding = 8,
  });

  final TextStyle timeStyle;
  final Color thumbColor;
  final Color activeColor;
  final Color inactiveColor;
  final double? sliderHeight;
  final double sliderPadding;

  @override
  State<SeekRow> createState() => _SeekRowState();
}

class _SeekRowState extends State<SeekRow> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final total = player.duration;
    return ValueListenableBuilder<Duration>(
      valueListenable: player.position,
      builder: (context, pos, _) {
        final ms = total.inMilliseconds;
        final value =
            _dragValue ??
            (ms > 0 ? (pos.inMilliseconds / ms).clamp(0.0, 1.0) : 0.0);
        final shown = _dragValue != null
            ? Duration(milliseconds: (_dragValue! * ms).round())
            : pos;
        return Row(
          children: [
            Text(formatTime(shown), style: widget.timeStyle),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.sliderPadding),
                child: SizedBox(
                  height: widget.sliderHeight ?? 32,
                  child: RetroSlider(
                    value: value,
                    thumbColor: widget.thumbColor,
                    activeColor: widget.activeColor,
                    inactiveColor: widget.inactiveColor,
                    onChanged: ms > 0
                        ? (v) => setState(() => _dragValue = v)
                        : null,
                    onChangeEnd: (v) async {
                      await player.seek(
                        Duration(milliseconds: (v * ms).round()),
                      );
                      if (mounted) setState(() => _dragValue = null);
                    },
                  ),
                ),
              ),
            ),
            Text(formatTime(total), style: widget.timeStyle),
          ],
        );
      },
    );
  }
}

/// Slider con los colores del diseño original.
class RetroSlider extends StatelessWidget {
  const RetroSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.thumbColor,
    required this.activeColor,
    required this.inactiveColor,
    this.onChangeEnd,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final Color thumbColor;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        thumbColor: thumbColor,
        activeTrackColor: activeColor,
        inactiveTrackColor: inactiveColor,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
        trackHeight: 4,
      ),
      child: Slider(
        value: value,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}
