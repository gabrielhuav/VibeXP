import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';

import 'native/native_bridge.dart';
import 'player/music_player.dart';
import 'player/player_controller.dart';
import 'ui/home.dart';
import 'ui/player_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const native = NativeBridge();
  // Nombre e id salen de app_identity.properties (vía Android).
  final info = await native.appInfo();
  await JustAudioBackground.init(
    androidNotificationChannelId: '${info.packageName}.audio',
    androidNotificationChannelName: info.name,
    androidNotificationOngoing: true,
  );
  final player = await PlayerController.create(native: native, info: info);
  runApp(VibeApp(player: player));
}

class VibeApp extends StatelessWidget {
  const VibeApp({super.key, required this.player, this.fontFallback});

  final MusicPlayer player;

  /// Fuentes de respaldo (solo para las capturas del README; en el teléfono
  /// los emojis salen de las fuentes del sistema).
  final List<String>? fontFallback;

  @override
  Widget build(BuildContext context) {
    return PlayerScope(
      player: player,
      child: MaterialApp(
        title: player.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF4FC3F7),
          useMaterial3: true,
          fontFamilyFallback: fontFallback,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
