import 'package:material_ui/material_ui.dart';

import '../player/app_mode.dart';
import 'modes/coming_soon_mode.dart';
import 'modes/desk_mode.dart';
import 'modes/phone_mode.dart';
import 'player_scope.dart';

/// Muestra el diseño elegido y un aviso mientras se analizan los graves.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final screen = switch (player.mode) {
      AppMode.phone => const PhoneModeScreen(),
      AppMode.desk => const DeskModeScreen(),
      AppMode.wheel => const ComingSoonModeScreen.wheel(),
      AppMode.gaming => const ComingSoonModeScreen.gaming(),
    };
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              // Cada modo ocupa toda la pantalla.
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              child: KeyedSubtree(key: ValueKey(player.mode), child: screen),
            ),
          ),
          if (player.isAnalyzing) const _AnalyzingBanner(),
        ],
      ),
    );
  }
}

class _AnalyzingBanner extends StatelessWidget {
  const _AnalyzingBanner();

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: 0,
    child: SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF4FC3F7)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF4FC3F7),
                ),
              ),
              SizedBox(width: 10),
              Text(
                'Preparando vibración…',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
