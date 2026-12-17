import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reproductor_retro/main.dart';
import 'package:reproductor_retro/player/app_mode.dart';
import 'package:reproductor_retro/ui/widgets/cassette.dart';
import 'package:reproductor_retro/ui/widgets/visualizer.dart';

import 'fake_player.dart';

Future<FakePlayer> _pump(
  WidgetTester tester,
  AppMode mode, {
  Size size = const Size(412, 892),
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final player = FakePlayer(mode: mode);
  await tester.pumpWidget(VibeApp(player: player));
  await tester.pump(const Duration(milliseconds: 500));
  return player;
}

void main() {
  for (final size in const [Size(412, 892), Size(360, 640)]) {
    testWidgets('Celular clásico se dibuja sin errores en $size', (
      tester,
    ) async {
      await _pump(tester, AppMode.phone, size: size);
      expect(find.text('Canción Uno'), findsOneWidget);
      expect(find.text('Options'), findsOneWidget);
      expect(find.text('VIBEXP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PC clásico se dibuja sin errores en $size', (tester) async {
      await _pump(tester, AppMode.desk, size: size);
      expect(find.text('Reproductor Clásico'), findsOneWidget);
      expect(find.text('🎨 CAMBIAR MODO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Play cambia el botón y vibra al tocar', (tester) async {
    final player = await _pump(tester, AppMode.phone);
    await tester.tap(find.text('▶'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(player.calls, containsAllInOrder(['tap', 'togglePlay']));
    expect(find.text('⏸'), findsOneWidget);
  });

  testWidgets('Tocar la pantalla cambia a cassette y luego a barras', (
    tester,
  ) async {
    await _pump(tester, AppMode.phone);
    await tester.tap(find.text('💿'));
    await tester.pumpAndSettle();
    expect(find.text('💿'), findsNothing);
    expect(find.byType(Cassette), findsOneWidget);
    await tester.tap(find.byType(Cassette));
    await tester.pumpAndSettle();
    expect(find.byType(Cassette), findsNothing);
    expect(find.byType(Visualizer), findsOneWidget);
  });

  testWidgets('Options abre el menú con Pistas', (tester) async {
    await _pump(tester, AppMode.phone);
    await tester.tap(find.text('Options'));
    await tester.pump();
    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('🎵 Pistas'), findsOneWidget);
    await tester.tap(find.text('❌ Cerrar Menú'));
    await tester.pump();
    expect(find.text('MENU'), findsNothing);
  });

  testWidgets('Cambiar modo pasa del celular a la PC', (tester) async {
    final player = await _pump(tester, AppMode.phone);
    await tester.ensureVisible(find.text('🎨 CAMBIAR MODO'));
    await tester.tap(find.text('🎨 CAMBIAR MODO'));
    await tester.pumpAndSettle();
    expect(find.text(' Seleccionar Modo'), findsOneWidget);
    await tester.tap(find.text('Reproductor Clásico de PC'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(player.mode, AppMode.desk);
    expect(find.text('Reproductor Clásico'), findsOneWidget);
  });

  testWidgets('Modos en construcción tienen botón para salir', (tester) async {
    await _pump(tester, AppMode.gaming);
    expect(find.text('MODO GAMING'), findsOneWidget);
    expect(find.text('🎨 CAMBIAR MODO'), findsOneWidget);
  });

  testWidgets('Ningún texto usa marcas comerciales', (tester) async {
    for (final mode in AppMode.values) {
      await _pump(tester, mode);
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ')
          .toLowerCase();
      for (final brand in [
        'nokia',
        'windows',
        'media player',
        'ipod',
        'winamp',
      ]) {
        expect(texts.contains(brand), isFalse, reason: '$brand en $mode');
      }
    }
  });

  testWidgets('Vibración y Acerca de se abren desde el menú', (tester) async {
    final player = await _pump(tester, AppMode.phone);
    await tester.tap(find.text('Options'));
    await tester.pump();
    await tester.tap(find.text('📳 Vibración'));
    await tester.pumpAndSettle();
    expect(find.text('Vibrar con la música'), findsOneWidget);
    await tester.tap(find.text('Probar vibración'));
    await tester.pump();
    expect(player.calls, contains('testVibration'));
    Navigator.of(tester.element(find.text('Vibrar con la música'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Options'));
    await tester.pump();
    await tester.tap(find.text('ℹ️ Acerca de'));
    await tester.pumpAndSettle();
    expect(find.textContaining('bloodalemin-ctrl'), findsWidgets);
    expect(find.textContaining('@gabrielhuav'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
