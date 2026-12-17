import 'package:material_ui/material_ui.dart';

import '../player_scope.dart';
import '../sheets.dart';

/// Modos que en el original quedaron "en construcción" (Rueda Clásica y
/// Gaming). Se respetan igual, y se agrega un botón para volver a elegir
/// modo, porque en el original no había forma de salir de aquí.
class ComingSoonModeScreen extends StatelessWidget {
  const ComingSoonModeScreen({
    super.key,
    required this.title,
    required this.background,
    required this.titleColor,
    required this.subtitleColor,
  });

  const ComingSoonModeScreen.wheel({super.key})
    : title = 'MODO RUEDA CLÁSICA',
      background = Colors.white,
      titleColor = Colors.black,
      subtitleColor = Colors.black;

  const ComingSoonModeScreen.gaming({super.key})
    : title = 'MODO GAMING',
      background = Colors.black,
      titleColor = Colors.yellow,
      subtitleColor = Colors.white;

  final String title;
  final Color background;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '(Diseño en construcción)',
                        style: TextStyle(color: subtitleColor, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF222222),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: vibeTap(context, () => openModes(context)),
                  child: const Text(
                    '🎨 CAMBIAR MODO',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
