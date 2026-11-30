// Opt-in screenshots for visual review of the smoke-tested screens.
//
//   flutter test test/presentation/screens_test.dart \
//     --dart-define=SCREENSHOTS=true
//
// writes PNGs to build/screenshots/. Off by default (CI never sets it).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_test/flutter_test.dart';

/// Whether this run captures screenshots.
const kScreenshots = bool.fromEnvironment('SCREENSHOTS');

/// Window sizes captured in screenshot mode: phone, tablet portrait, tablet
/// landscape.
const kScreenshotSizes = [Size(390, 1400), Size(834, 1194), Size(1194, 834)];

/// Loads the app fonts and Material icons, which `flutter test` does not load
/// by itself (text would render as boxes).
///
/// Also stubs path_provider: capturing runs real async work, during which
/// cached_network_image asks for a cache directory.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized()
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => Directory.systemTemp.createTempSync('shots').path,
      );
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final bytes = File(p).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('DM Sans', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      'assets/fonts/DMSans-$w.ttf',
  ]);
  await load('Newsreader', [
    for (final w in ['Regular', 'Medium', 'SemiBold'])
      'assets/fonts/Newsreader-$w.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final icons = '$flutterRoot/bin/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf';
    if (File(icons).existsSync()) await load('MaterialIcons', [icons]);
  }
}

final _taken = <String, int>{};

/// Writes the render tree under [boundaryKey] to build/screenshots/, named
/// after the test (with [prefix], e.g. `dark_`).
Future<void> captureScreenshot(
  WidgetTester tester,
  GlobalKey boundaryKey, {
  String prefix = '',
}) async {
  final base = prefix +
      tester.testDescription
          .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
          .replaceAll(RegExp(r'_+$'), '');
  final n = _taken.update(base, (v) => v + 1, ifAbsent: () => 1);
  final name = n == 1 ? base : '${base}_$n';
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/$name.png')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}
