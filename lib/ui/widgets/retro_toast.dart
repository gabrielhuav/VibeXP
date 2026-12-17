import 'dart:async';

import 'package:material_ui/material_ui.dart';

OverlayEntry? _current;
Timer? _timer;

/// Aviso corto abajo de la pantalla, como el Toast de Android del original.
void showRetroToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _timer?.cancel();
  _current?.remove();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 24,
      right: 24,
      bottom: 64,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: const Color(0xEE303030),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _current = entry;
  overlay.insert(entry);
  _timer = Timer(const Duration(seconds: 2), () {
    if (_current == entry) {
      entry.remove();
      _current = null;
    }
  });
}
