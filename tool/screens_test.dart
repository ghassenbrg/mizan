import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/controller.dart';
import 'package:mizan/main.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/ui/shell.dart';
import 'package:image/image.dart' as img;
import 'package:timezone/data/latest.dart' as zones;
import '../test/journey_test.dart' show Memory;

void main() {
  zones.initializeTimeZones();
  testWidgets('Render Flutter screens and platform icons on macOS', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.runAsync(() async {
      for (final entry in {
        'Roboto': '/System/Library/Fonts/SFNS.ttf',
        'MaterialIcons':
            '${Platform.resolvedExecutable.split('/artifacts/').first}/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        await (FontLoader(entry.key)..addFont(
              Future.value(
                ByteData.sublistView(File(entry.value).readAsBytesSync()),
              ),
            ))
            .load();
      }
    });
    Future<void> capture(String file, [double ratio = 2]) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: ratio);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List();
        File(file).writeAsBytesSync(bytes);
        image.dispose();
      });
    }

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    final c = Controller(Memory(), Profile(), frozen: '2026-12-26');
    await tester.pumpWidget(RepaintBoundary(key: key, child: Mizan(c)));
    await tester.pumpAndSettle();
    await capture('docs/screenshots/setup.png');
    await c.open('demo');
    for (final (i, name) in [
      (0, 'home'),
      (1, 'wealth'),
      (2, 'calendar'),
      (3, 'settings'),
      (0, 'dark'),
    ]) {
      if (name == 'dark') {
        tester.binding.platformDispatcher.platformBrightnessTestValue =
            Brightness.dark;
      }
      c.select(i);
      await tester.pumpAndSettle();
      await capture('docs/screenshots/$name.png');
    }
    tester.view.physicalSize = const Size.square(512);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const ColoredBox(
          color: green,
          child: Center(child: Rosette(size: 356, color: Colors.white)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('build/rosette.png');
    final icon = img
        .decodePng(File('build/rosette.png').readAsBytesSync())!
        .convert(numChannels: 3);
    void write(String path, int size) => File(path).writeAsBytesSync(
      img.encodePng(
        img.copyResize(
          icon,
          width: size,
          interpolation: img.Interpolation.average,
        ),
      ),
    );
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    for (final x in jsonDecode(
      File('$ios/Contents.json').readAsStringSync(),
    )['images']) {
      write(
        '$ios/${x["filename"]}',
        (double.parse(x['size'].split('x').first) * int.parse(x['scale'][0]))
            .round(),
      );
    }
    for (final e in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      write(
        'android/app/src/main/res/mipmap-${e.key}/ic_launcher.png',
        e.value,
      );
    }
    tester.binding.platformDispatcher.clearAllTestValues();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
