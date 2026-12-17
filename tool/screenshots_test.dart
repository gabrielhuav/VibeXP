// Genera las capturas del README (no es parte de las pruebas normales).
// Uso: flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reproductor_retro/main.dart';
import 'package:reproductor_retro/player/app_mode.dart';
import 'package:reproductor_retro/ui/widgets/cassette.dart';

import '../test/fake_player.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  const fonts = '/opt/sdk/flutter/bin/cache/artifacts/material_fonts';
  setUpAll(() async {
    await _font('Roboto', [
      '$fonts/Roboto-Regular.ttf',
      '$fonts/Roboto-Bold.ttf',
      '$fonts/Roboto-Medium.ttf',
      '$fonts/Roboto-Black.ttf',
    ]);
    await _font('monospace', [
      '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',
    ]);
    await _font('Emoji', ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
  });

  Future<void> shot(
    WidgetTester tester,
    AppMode mode,
    String name, {
    Future<void> Function()? before,
  }) async {
    const size = Size(412, 915);
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final player = FakePlayer(mode: mode)
      ..isPlaying = false
      ..duration = const Duration(minutes: 3, seconds: 42);
    player.position.value = const Duration(minutes: 1, seconds: 7);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: VibeApp(player: player, fontFallback: const ['Emoji']),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    if (before != null) await before();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('docs/screenshots').createSync(recursive: true);
      File('docs/screenshots/$name.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  testWidgets('captura celular', (t) => shot(t, AppMode.phone, 'phone'));
  testWidgets(
    'captura celular cassette',
    (t) => shot(
      t,
      AppMode.phone,
      'phone-cassette',
      before: () async {
        await t.tap(find.text('💿'));
        await t.pumpAndSettle();
      },
    ),
  );
  testWidgets('captura pc', (t) => shot(t, AppMode.desk, 'desk'));
  testWidgets(
    'captura pc cassette',
    (t) => shot(
      t,
      AppMode.desk,
      'desk-cassette',
      before: () async {
        await t.tap(find.byType(Center).first, warnIfMissed: false);
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(find.byType(Cassette), findsWidgets);
      },
    ),
  );
}
