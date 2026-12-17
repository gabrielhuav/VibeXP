import 'package:material_ui/material_ui.dart';

import '../sheets.dart';

/// Desplazamiento vertical que, como en el original, abre la biblioteca al
/// deslizar hacia abajo estando hasta arriba.
class SwipeDownScroll extends StatefulWidget {
  const SwipeDownScroll({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  State<SwipeDownScroll> createState() => _SwipeDownScrollState();
}

class _SwipeDownScrollState extends State<SwipeDownScroll> {
  bool _open = false;

  bool _onNotification(OverscrollNotification n) {
    final delta = n.dragDetails?.delta.dy ?? 0;
    if (!_open && n.overscroll < 0 && delta > 15) {
      _open = true;
      openLibrary(context).whenComplete(() => _open = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<OverscrollNotification>(
      onNotification: _onNotification,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}
