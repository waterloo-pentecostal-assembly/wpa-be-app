// Guards the colour palettes in lib/presentation/design_system/palette.dart.
// Run this after changing a colour: it fails when a text / background pair
// is no longer readable (WCAG contrast ratio).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';

/// WCAG relative luminance.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio, 1 to 21.
double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Body text (WCAG AA).
const _text = 4.5;

/// Large or bold text, icons and secondary labels (WCAG AA large).
const _large = 3.0;

// Two pairs of the original light design sit a hair under AA; these floors
// keep them from getting any worse.

/// Inactive navigation labels (light design: 2.99:1).
const _navLabel = 2.95;

/// Small bold warm labels on amber-pale (light design: 4.46:1).
const _warmLabel = 4.4;

void main() {
  for (final (name, p) in [
    ('light', AppPalette.light),
    ('dark', AppPalette.dark),
  ]) {
    group('$name palette', () {
      // (foreground, background, minimum ratio, description)
      final pairs = <(Color, Color, double, String)>[
        (p.ink, p.paper, _text, 'ink on paper'),
        (p.ink, p.surface, _text, 'ink on surface'),
        (p.inkReading, p.paper, _text, 'reading text on paper'),
        (p.inkQuote, p.surface, _text, 'quotes on surface'),
        (p.inkSoft, p.paper, _text, 'secondary text on paper'),
        (p.inkSoft, p.surface, _text, 'secondary text on surface'),
        (p.inkFaint, p.surface, _large, 'hints on surface'),
        (p.inkFaint, p.chrome, _navLabel, 'inactive nav labels'),
        (p.sage, p.paper, _text, 'sage text on paper'),
        (p.sage, p.surface, _text, 'sage text on surface'),
        (p.sage, p.sagePale, _large, 'sage icons on sage-pale tiles'),
        (p.sage, p.chrome, _large, 'selected nav label'),
        (p.sageInk, p.sageSoft, _text, 'text on sage-soft'),
        (p.sageInk, p.sagePale, _text, 'text on sage-pale'),
        (Colors.white, p.sageFill, _text, 'white on filled buttons'),
        (Colors.white, p.sageDark, _text, 'white on hero cards'),
        (Colors.white, p.sageGlow, _large, 'white on hero highlight'),
        (p.onHeroSoft, p.sageDark, _text, 'soft text on hero cards'),
        (p.sageDark, p.onHeroWarm, _text, 'icons on hero badges'),
        (p.amberDeep, p.amberPale, _warmLabel, 'warm text on amber-pale'),
        (p.amberDeep, p.surface, _text, 'warm text on surface'),
        (p.amber, p.surface, _large, 'warm markers on surface'),
        (p.lavenderDeep, p.lavender, _text, 'lavender avatar initials'),
        (p.mistDeep, p.mist, _text, 'mist avatar initials'),
        (p.error, p.surface, _text, 'error text on surface'),
        (p.error, p.errorPale, _large, 'error icons on error-pale'),
        (Colors.white, p.errorFill, _text, 'white on destructive buttons'),
        (p.success, p.surface, _large, 'success icons on surface'),
      ];
      for (final (fg, bg, min, what) in pairs) {
        test('$what is readable', () {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(min),
            reason: '$what: ${contrast(fg, bg).toStringAsFixed(2)}:1',
          );
        });
      }

      test('builds a theme of the right brightness', () {
        final theme = buildAppTheme(p);
        expect(theme.brightness, p.brightness);
        expect(theme.colorScheme.brightness, p.brightness);
        expect(theme.scaffoldBackgroundColor, p.paper);
        expect(theme.extension<AppPalette>(), same(p));
      });
    });
  }

  test('buildAppTheme() is the light theme', () {
    expect(buildAppTheme().extension<AppPalette>(), same(AppPalette.light));
  });

  test('lerp ends on each palette', () {
    const a = AppPalette.light;
    const b = AppPalette.dark;
    expect(a.lerp(b, 0).ink, a.ink);
    expect(a.lerp(b, 1).ink, b.ink);
    expect(a.lerp(b, 1).brightness, Brightness.dark);
  });

  testWidgets('context.colors follows the theme', (tester) async {
    late AppPalette light, dark, bare;
    Widget probe(void Function(AppPalette) out) => Builder(builder: (c) {
          out(c.colors);
          return const SizedBox();
        });
    // A new key each time, so the theme does not animate from the last one.
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: buildAppTheme(),
      home: probe((p) => light = p),
    ));
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: buildAppTheme(AppPalette.dark),
      home: probe((p) => dark = p),
    ));
    // No palette extension: falls back by brightness.
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: ThemeData(brightness: Brightness.dark),
      home: probe((p) => bare = p),
    ));
    expect(light, same(AppPalette.light));
    expect(dark, same(AppPalette.dark));
    expect(bare, same(AppPalette.dark));
  });

  group('native launch screens match the page colour', () {
    String hex(Color c) => c
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();

    String androidColor(String values) {
      final xml = File('android/app/src/main/res/$values/colors.xml')
          .readAsStringSync();
      return RegExp(r'name="launch_background">#([0-9A-Fa-f]{6})<')
          .firstMatch(xml)!
          .group(1)!
          .toUpperCase();
    }

    test('Android', () {
      expect(androidColor('values'), hex(AppPalette.light.paper));
      expect(androidColor('values-night'), hex(AppPalette.dark.paper));
    });

    test('iOS', () {
      final json = jsonDecode(File(
        'ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json',
      ).readAsStringSync()) as Map<String, dynamic>;
      String colour(Map<String, dynamic> entry) {
        final c = (entry['color'] as Map)['components'] as Map;
        String part(String k) => (c[k] as String).substring(2).toUpperCase();
        return part('red') + part('green') + part('blue');
      }

      final colours = (json['colors'] as List).cast<Map<String, dynamic>>();
      final light = colours.firstWhere((e) => e['appearances'] == null);
      final dark = colours.firstWhere((e) => e['appearances'] != null);
      expect(colour(light), hex(AppPalette.light.paper));
      expect(colour(dark), hex(AppPalette.dark.paper));
    });
  });
}
