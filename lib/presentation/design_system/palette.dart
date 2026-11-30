import 'package:material_ui/material_ui.dart';

/// Every colour the app paints with, for one brightness.
///
/// ## Changing the light theme
///
/// Edit the hex values in [AppPalette.light] below. Nothing else needs to
/// change: the Material theme (`buildAppTheme` in `theme.dart`) and every
/// widget read their colours from the palette through `context.colors`.
/// Keep each token's *role* (described on its field) when you pick a new
/// value, and run `flutter test test/presentation/palette_test.dart`, which
/// checks the text / background pairs still have readable contrast.
///
/// [AppPalette.dark] is the dark-mode counterpart and follows the same rules.
///
/// If you change [paper], also change the native launch screen colour, which
/// is shown before Flutter starts: `android/app/src/main/res/values/colors.xml`
/// (`values-night` for dark) and
/// `ios/Runner/Assets.xcassets/LaunchBackground.colorset`. The palette test
/// fails until they match.
///
/// ## Using colours in widgets
///
/// `context.colors.sage`, `context.colors.surface`, … (see the `ThemeContext`
/// extension in `theme.dart`). Never use a raw `Color(0x…)` in a widget: it
/// would not follow the user's light / dark choice.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.inkReading,
    required this.inkQuote,
    required this.paper,
    required this.surface,
    required this.chrome,
    required this.placeholder,
    required this.sage,
    required this.sageFill,
    required this.sageInk,
    required this.sageDark,
    required this.sageDeep,
    required this.sageGlow,
    required this.sageSoft,
    required this.sagePale,
    required this.sageWash,
    required this.sageLine,
    required this.onHeroSoft,
    required this.onHeroWarm,
    required this.amber,
    required this.amberDeep,
    required this.amberPale,
    required this.amberLine,
    required this.line,
    required this.inputLine,
    required this.lavender,
    required this.lavenderDeep,
    required this.mist,
    required this.mistDeep,
    required this.slate,
    required this.success,
    required this.error,
    required this.errorFill,
    required this.errorPale,
    required this.shadowSoft,
    required this.shadowRaised,
  });

  /// The "sage & paper" light theme (Figma: *Modernize Bible Engagement
  /// App*). EDIT HERE to change the light colour theme.
  static const light = AppPalette(
    brightness: Brightness.light,
    // Text.
    ink: Color(0xff1c2b27),
    inkSoft: Color(0xff68716d),
    inkFaint: Color(0xff8a9390),
    inkReading: Color(0xff26332f),
    inkQuote: Color(0xff35413f),
    // Backgrounds.
    paper: Color(0xfff7f5ef),
    surface: Color(0xffffffff),
    chrome: Color(0xfffaf9f5),
    placeholder: Color(0xffe6e8e1),
    // Brand.
    sage: Color(0xff3e6b60),
    sageFill: Color(0xff3e6b60),
    sageInk: Color(0xff1b3b33),
    sageDark: Color(0xff1b3b33),
    sageDeep: Color(0xff0b241d),
    sageGlow: Color(0xff527d70),
    sageSoft: Color(0xffdce9e3),
    sagePale: Color(0xffeef4f0),
    sageWash: Color(0xfff7faf8),
    sageLine: Color(0xffb8cec1),
    onHeroSoft: Color(0xffdce9e3),
    onHeroWarm: Color(0xfff5eadb),
    // Warm accent.
    amber: Color(0xffb87936),
    amberDeep: Color(0xff946025),
    amberPale: Color(0xfff5eadb),
    amberLine: Color(0xffe5cfb3),
    // Lines.
    line: Color(0xffdedfd8),
    inputLine: Color(0xffd5dcd8),
    // Muted accents.
    lavender: Color(0xffe9e1ef),
    lavenderDeep: Color(0xff6a5675),
    mist: Color(0xffdce8e2),
    mistDeep: Color(0xff456b75),
    slate: Color(0xff6d8ea5),
    // Status.
    success: Color(0xff3e8a5f),
    error: Color(0xffb3402f),
    errorFill: Color(0xffb3402f),
    errorPale: Color(0xfffbeae6),
    // Shadows.
    shadowSoft: [
      BoxShadow(color: Color(0x121b3b33), blurRadius: 16, offset: Offset(0, 4)),
    ],
    shadowRaised: [
      BoxShadow(
        color: Color(0x1a1b3b33),
        blurRadius: 36,
        offset: Offset(0, 12),
      ),
    ],
  );

  /// Dark theme: the same roles on a deep green-black "paper". Tints become
  /// dark tints, and text and accents are lightened so they stay readable.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    // Text.
    ink: Color(0xffe4e9e6),
    inkSoft: Color(0xffa3ada9),
    inkFaint: Color(0xff7f8a86),
    inkReading: Color(0xffd9e0dc),
    inkQuote: Color(0xffcdd5d1),
    // Backgrounds.
    paper: Color(0xff101614),
    surface: Color(0xff19201e),
    chrome: Color(0xff141b19),
    placeholder: Color(0xff262e2b),
    // Brand.
    sage: Color(0xff8dbfae),
    sageFill: Color(0xff3f7366),
    sageInk: Color(0xffbfdfd2),
    sageDark: Color(0xff1c3a32),
    sageDeep: Color(0xff07170f),
    sageGlow: Color(0xff3f6a5e),
    sageSoft: Color(0xff263b34),
    sagePale: Color(0xff1c2925),
    sageWash: Color(0xff17221f),
    sageLine: Color(0xff36524a),
    onHeroSoft: Color(0xffcfe2da),
    onHeroWarm: Color(0xfff0e0c9),
    // Warm accent.
    amber: Color(0xffd49a52),
    amberDeep: Color(0xffe6b981),
    amberPale: Color(0xff2f261a),
    amberLine: Color(0xff4f3f29),
    // Lines.
    line: Color(0xff2b3431),
    inputLine: Color(0xff3c4743),
    // Muted accents.
    lavender: Color(0xff2b2531),
    lavenderDeep: Color(0xffcbb8d8),
    mist: Color(0xff1f2d2c),
    mistDeep: Color(0xff96bec8),
    slate: Color(0xff8eadc3),
    // Status.
    success: Color(0xff66b88a),
    error: Color(0xffec8573),
    errorFill: Color(0xffb4473a),
    errorPale: Color(0xff3b211d),
    // Shadows.
    shadowSoft: [
      BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
    shadowRaised: [
      BoxShadow(
        color: Color(0x59000000),
        blurRadius: 36,
        offset: Offset(0, 12),
      ),
    ],
  );

  /// The palette for [brightness].
  static AppPalette of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  final Brightness brightness;

  // Text.

  /// Primary text and icons (`--ink`).
  final Color ink;

  /// Secondary text (`--ink-soft`).
  final Color inkSoft;

  /// Tertiary text, hints, inactive icons.
  final Color inkFaint;

  /// Scripture and long-form reading text (slightly softer than [ink]).
  final Color inkReading;

  /// Community post bodies and pull quotes.
  final Color inkQuote;

  // Backgrounds.

  /// App background behind pages, dialogs and sheets (`--paper`).
  final Color paper;

  /// Cards, inputs, menus (`--surface`).
  final Color surface;

  /// Navigation bar and rail.
  final Color chrome;

  /// Image placeholders and skeletons.
  final Color placeholder;

  // Brand.

  /// Brand colour for text, icons, borders, focus rings and indicators on
  /// [paper] / [surface] (`--sage`).
  final Color sage;

  /// Brand colour as a filled background behind white text and icons
  /// (filled buttons, selected pills and tabs, FAB).
  final Color sageFill;

  /// Text and icons on [sageSoft] / [sagePale] tints.
  final Color sageInk;

  /// Dark hero cards and overlays behind white text (`--sage-dark`). Stays
  /// dark in both themes.
  final Color sageDark;

  /// Darkest end of hero gradients and image scrims. Stays dark.
  final Color sageDeep;

  /// Highlight at the start of hero gradients. Stays dark enough for white
  /// text.
  final Color sageGlow;

  /// Selected nav pill, avatar fill, progress tracks (`--sage-soft`).
  final Color sageSoft;

  /// Icon tiles, selected rows, completed days (`--sage-pale`).
  final Color sagePale;

  /// Very light sage card background (completed content rows).
  final Color sageWash;

  /// Border of completed / selected sage surfaces.
  final Color sageLine;

  /// Soft sage text, icons and progress on hero cards ([sageDark] gradients
  /// and image scrims), which are dark in both themes.
  final Color onHeroSoft;

  /// Warm accent (markers, icon tiles) on hero cards.
  final Color onHeroWarm;

  // Warm accent.

  /// Warm accent for markers, stripes and icons (`--amber`).
  final Color amber;

  /// Warm accent text on [amberPale] (and on [surface]).
  final Color amberDeep;

  /// Warm tint: saved verses, prayer feature, badges (`--amber-pale`).
  final Color amberPale;

  /// Border of [amberPale] cards.
  final Color amberLine;

  // Lines.

  /// Hairlines and card borders (`--line`).
  final Color line;

  /// Input, checkbox and switch-track borders.
  final Color inputLine;

  // Muted accents (avatars, admin queue kinds). Each `*Deep` is the text
  // colour on its pale partner.

  final Color lavender;
  final Color lavenderDeep;
  final Color mist;
  final Color mistDeep;
  final Color slate;

  // Status.

  final Color success;

  /// Error text, icons and borders.
  final Color error;

  /// Error as a filled background behind white text (destructive buttons,
  /// error toasts).
  final Color errorFill;

  /// Error tint behind [error] icons.
  final Color errorPale;

  /// Warning (the warm accent).
  Color get warning => amber;

  // Shadows.

  /// Cards and pills (`--shadow-soft`).
  final List<BoxShadow> shadowSoft;

  /// Hero cards and floating elements (`--shadow`).
  final List<BoxShadow> shadowRaised;

  /// Day tab colours by status.
  Color get dayCompleted => sagePale;
  Color get dayLate => amberPale;
  Color get dayNeutral => surface;

  bool get isDark => brightness == Brightness.dark;

  @override
  AppPalette copyWith() => this;

  /// Cross-fades every colour when the theme animates between light and dark.
  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      ink: c(ink, other.ink),
      inkSoft: c(inkSoft, other.inkSoft),
      inkFaint: c(inkFaint, other.inkFaint),
      inkReading: c(inkReading, other.inkReading),
      inkQuote: c(inkQuote, other.inkQuote),
      paper: c(paper, other.paper),
      surface: c(surface, other.surface),
      chrome: c(chrome, other.chrome),
      placeholder: c(placeholder, other.placeholder),
      sage: c(sage, other.sage),
      sageFill: c(sageFill, other.sageFill),
      sageInk: c(sageInk, other.sageInk),
      sageDark: c(sageDark, other.sageDark),
      sageDeep: c(sageDeep, other.sageDeep),
      sageGlow: c(sageGlow, other.sageGlow),
      sageSoft: c(sageSoft, other.sageSoft),
      sagePale: c(sagePale, other.sagePale),
      sageWash: c(sageWash, other.sageWash),
      sageLine: c(sageLine, other.sageLine),
      onHeroSoft: c(onHeroSoft, other.onHeroSoft),
      onHeroWarm: c(onHeroWarm, other.onHeroWarm),
      amber: c(amber, other.amber),
      amberDeep: c(amberDeep, other.amberDeep),
      amberPale: c(amberPale, other.amberPale),
      amberLine: c(amberLine, other.amberLine),
      line: c(line, other.line),
      inputLine: c(inputLine, other.inputLine),
      lavender: c(lavender, other.lavender),
      lavenderDeep: c(lavenderDeep, other.lavenderDeep),
      mist: c(mist, other.mist),
      mistDeep: c(mistDeep, other.mistDeep),
      slate: c(slate, other.slate),
      success: c(success, other.success),
      error: c(error, other.error),
      errorFill: c(errorFill, other.errorFill),
      errorPale: c(errorPale, other.errorPale),
      shadowSoft: BoxShadow.lerpList(shadowSoft, other.shadowSoft, t)!,
      shadowRaised: BoxShadow.lerpList(shadowRaised, other.shadowRaised, t)!,
    );
  }
}
