import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'tokens.dart';

export 'palette.dart';

/// UI typeface.
const kSansFont = 'DM Sans';

/// Display and reading serif.
const kSerifFont = 'Newsreader';

/// App-specific text styles that have no Material [TextTheme] role.
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({
    required this.input,
    required this.muted,
    required this.link,
    required this.hint,
    required this.verseNumber,
    required this.authButton,
    required this.eyebrow,
    required this.reading,
    required this.quote,
    required this.stat,
    required this.buttonSmall,
  });

  /// Text typed into fields (15/500 ink).
  final TextStyle input;

  /// Secondary text (14/400 ink-soft).
  final TextStyle muted;

  /// Inline links (14/600 sage).
  final TextStyle link;

  /// Field hints (15/400 faint).
  final TextStyle hint;

  /// Verse numbers in scripture (11/700 sage).
  final TextStyle verseNumber;

  /// Primary authentication button label (15/600 white).
  final TextStyle authButton;

  /// Upper-case tracked label above titles ("A MOMENT TO PAUSE").
  final TextStyle eyebrow;

  /// Scripture and long-form reading (serif 19/500, line height 1.62).
  final TextStyle reading;

  /// Community post bodies and pull quotes (serif 18/500).
  final TextStyle quote;

  /// Big serif numbers in stat rows (serif 26/600).
  final TextStyle stat;

  /// Small pill / soft button labels (12/700).
  final TextStyle buttonSmall;

  /// The theme's styles, or the app defaults for the ambient brightness when
  /// the theme has none (e.g. a bare `MaterialApp` in tests).
  static AppTextStyles of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppTextStyles>() ??
        (theme.brightness == Brightness.dark ? _darkDefaults : _lightDefaults);
  }

  static final AppTextStyles _lightDefaults =
      buildAppTheme().extension<AppTextStyles>()!;
  static final AppTextStyles _darkDefaults =
      buildAppTheme(AppPalette.dark).extension<AppTextStyles>()!;

  @override
  AppTextStyles copyWith() => this;

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTextStyles(
      input: l(input, other.input),
      muted: l(muted, other.muted),
      link: l(link, other.link),
      hint: l(hint, other.hint),
      verseNumber: l(verseNumber, other.verseNumber),
      authButton: l(authButton, other.authButton),
      eyebrow: l(eyebrow, other.eyebrow),
      reading: l(reading, other.reading),
      quote: l(quote, other.quote),
      stat: l(stat, other.stat),
      buttonSmall: l(buttonSmall, other.buttonSmall),
    );
  }
}

/// Font helpers whose default colour is the palette's [AppPalette.ink].
class _Fonts {
  const _Fonts(this.c);

  final AppPalette c;

  TextStyle sans(
    double size,
    FontWeight weight, {
    Color? color,
    double? height,
    double? spacing,
  }) =>
      TextStyle(
        fontFamily: kSansFont,
        fontSize: size,
        fontWeight: weight,
        color: color ?? c.ink,
        height: height,
        letterSpacing: spacing,
      );

  TextStyle serif(
    double size,
    FontWeight weight, {
    Color? color,
    double? height,
    double? spacing,
  }) =>
      TextStyle(
        fontFamily: kSerifFont,
        fontSize: size,
        fontWeight: weight,
        color: color ?? c.ink,
        height: height,
        letterSpacing: spacing,
      );
}

/// Text roles. Serif (Newsreader) for display/headline/titleLarge, sans
/// (DM Sans) for everything else.
TextTheme _textTheme(_Fonts f) => TextTheme(
      displayLarge: f.serif(44, FontWeight.w600, height: 1.0, spacing: -1.1),
      displayMedium: f.serif(38, FontWeight.w600, height: 1.02, spacing: -0.9),
      displaySmall: f.serif(34, FontWeight.w600, height: 1.05, spacing: -0.8),
      headlineLarge: f.serif(32, FontWeight.w600, height: 1.08, spacing: -0.8),
      headlineMedium: f.serif(28, FontWeight.w600, height: 1.1, spacing: -0.5),
      headlineSmall: f.serif(25, FontWeight.w600, height: 1.15, spacing: -0.4),
      titleLarge: f.serif(21, FontWeight.w600, height: 1.2, spacing: -0.2),
      titleMedium: f.sans(16, FontWeight.w600, height: 1.3),
      titleSmall: f.sans(14, FontWeight.w600, height: 1.3),
      labelLarge: f.sans(14, FontWeight.w600, height: 1.25),
      labelMedium: f.sans(13, FontWeight.w600, height: 1.25),
      labelSmall: f.sans(11, FontWeight.w500, color: f.c.inkSoft, height: 1.3),
      bodyLarge: f.sans(16, FontWeight.w400, height: 1.5),
      bodyMedium: f.sans(14, FontWeight.w400, height: 1.45),
      bodySmall: f.sans(12, FontWeight.w400, color: f.c.inkSoft, height: 1.4),
    );

/// Material 3 theme built from [c]: [AppPalette.light] (the default) or
/// [AppPalette.dark]. Colours come only from the palette; to change the
/// colour theme edit `palette.dart`, not this function.
ThemeData buildAppTheme([AppPalette c = AppPalette.light]) {
  final f = _Fonts(c);
  final scheme = ColorScheme.fromSeed(
    brightness: c.brightness,
    seedColor: c.sage,
    primary: c.sage,
    onPrimary: c.isDark ? c.sageDeep : Colors.white,
    primaryContainer: c.sageSoft,
    onPrimaryContainer: c.sageInk,
    secondary: c.amber,
    onSecondary: c.isDark ? c.sageDeep : Colors.white,
    secondaryContainer: c.amberPale,
    onSecondaryContainer: c.amberDeep,
    tertiary: c.sageDark,
    surface: c.surface,
    onSurface: c.ink,
    onSurfaceVariant: c.inkSoft,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.paper,
    surfaceContainer: c.sagePale,
    surfaceContainerHigh: c.sagePale,
    surfaceContainerHighest: c.sageSoft,
    outline: c.inputLine,
    outlineVariant: c.line,
    error: c.error,
    onError: c.isDark ? c.sageDeep : Colors.white,
    errorContainer: c.errorPale,
    surfaceTint: Colors.transparent,
  );
  final text = _textTheme(f);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.lg),
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
    borderSide: BorderSide(color: c.inputLine),
  );
  WidgetStateProperty<Color?> selected(Color on, Color? off) =>
      WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? on : off,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kSansFont,
    textTheme: text,
    scaffoldBackgroundColor: c.paper,
    canvasColor: c.paper,
    splashFactory: InkSparkle.splashFactory,
    highlightColor: c.sage.withValues(alpha: 0.04),
    splashColor: c.sage.withValues(alpha: 0.08),
    iconTheme: IconThemeData(color: c.ink, size: AppSizes.icon),
    appBarTheme: AppBarTheme(
      backgroundColor: c.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge,
    ),
    dividerTheme: DividerThemeData(
      color: c.line,
      space: 1,
      thickness: 1,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        side: BorderSide(color: c.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.sageFill,
        foregroundColor: Colors.white,
        disabledBackgroundColor: c.sageFill.withValues(alpha: 0.25),
        disabledForegroundColor: Colors.white.withValues(alpha: 0.9),
        minimumSize: const Size(64, 46),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: buttonShape,
        textStyle: text.labelLarge,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.sage,
        backgroundColor: c.surface,
        minimumSize: const Size(64, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        side: BorderSide(color: c.line),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.sage,
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.surface,
        foregroundColor: c.sage,
        elevation: 0,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.ink),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.sageFill,
      foregroundColor: Colors.white,
      elevation: 2,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: f.sans(15, FontWeight.w400, color: c.inkFaint),
      labelStyle: f.sans(14, FontWeight.w500, color: c.inkSoft),
      floatingLabelStyle: f.sans(14, FontWeight.w600, color: c.sage),
      helperStyle: text.bodySmall,
      errorStyle: f.sans(12, FontWeight.w500, color: c.error),
      prefixIconColor: c.inkSoft,
      suffixIconColor: c.inkSoft,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      disabledBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: c.line),
      ),
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: c.sage, width: 1.5),
      ),
      errorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: c.error),
      ),
      focusedErrorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: c.error, width: 1.5),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.sage,
      selectionColor: c.sageSoft,
      selectionHandleColor: c.sage,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface,
      selectedColor: c.sageFill,
      disabledColor: c.sagePale,
      checkmarkColor: Colors.white,
      deleteIconColor: c.sage,
      side: BorderSide(color: c.line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      // Plain styles: ChoiceChip doesn't resolve a WidgetStateTextStyle
      // here, which dropped the font. Selected chips use the secondary style.
      labelStyle: f.sans(13, FontWeight.w600, color: c.inkSoft),
      secondaryLabelStyle: f.sans(13, FontWeight.w600, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: f.serif(23, FontWeight.w600, height: 1.15),
      contentTextStyle:
          f.sans(14, FontWeight.w400, color: c.inkSoft, height: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.paper,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: c.paper,
      showDragHandle: true,
      dragHandleColor: c.inputLine,
      constraints: const BoxConstraints(maxWidth: 720),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: c.isDark ? Colors.black : c.sageDark.withValues(alpha: 0.25),
      textStyle: f.sans(14, FontWeight.w500),
      labelTextStyle: WidgetStatePropertyAll(f.sans(14, FontWeight.w500)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: c.line),
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.sageDark,
      contentTextStyle: f.sans(14, FontWeight.w500, color: Colors.white),
      // The snackbar stays dark sage in both themes.
      actionTextColor: c.isDark ? c.sageInk : c.sageSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.sageDark,
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      textStyle: f.sans(12, FontWeight.w500, color: Colors.white),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.ink,
      unselectedLabelColor: c.inkSoft,
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge,
      dividerColor: Colors.transparent,
      indicatorColor: c.sage,
      indicatorSize: TabBarIndicatorSize.label,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      tabAlignment: TabAlignment.start,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.sage,
      textColor: c.ink,
      titleTextStyle: text.titleSmall,
      subtitleTextStyle: text.bodySmall,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.sage,
      linearTrackColor: c.sageSoft,
      circularTrackColor: Colors.transparent,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.sage,
      inactiveTrackColor: c.sageSoft,
      thumbColor: c.sage,
      overlayColor: c.sage.withValues(alpha: 0.12),
      secondaryActiveTrackColor: c.sageLine,
      trackHeight: 4,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: selected(c.sageFill, c.inputLine),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: selected(c.sageFill, Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: BorderSide(color: c.inputLine, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: selected(c.sage, c.inkFaint),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.chrome,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      indicatorColor: c.sageSoft,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      elevation: 0,
      height: 70,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 22,
          color: s.contains(WidgetState.selected) ? c.sage : c.inkFaint,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => f.sans(
          12,
          FontWeight.w600,
          color: s.contains(WidgetState.selected) ? c.sage : c.inkFaint,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.chrome,
      indicatorColor: c.sageSoft,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      useIndicator: true,
      minWidth: 88,
      minExtendedWidth: 232,
      groupAlignment: -0.85,
      selectedIconTheme: IconThemeData(color: c.sage, size: 22),
      unselectedIconTheme: IconThemeData(color: c.inkFaint, size: 22),
      selectedLabelTextStyle: f.sans(13, FontWeight.w700, color: c.sage),
      unselectedLabelTextStyle: f.sans(13, FontWeight.w600, color: c.inkFaint),
    ),
    extensions: [
      c,
      AppTextStyles(
        input: f.sans(15, FontWeight.w500, height: 1.4),
        muted: f.sans(14, FontWeight.w400, color: c.inkSoft),
        link: f.sans(14, FontWeight.w600, color: c.sage),
        hint: f.sans(15, FontWeight.w400, color: c.inkFaint),
        verseNumber: f.sans(11, FontWeight.w700, color: c.sage),
        authButton: f.sans(15, FontWeight.w600, color: Colors.white),
        eyebrow: f.sans(
          11,
          FontWeight.w700,
          color: c.sage,
          spacing: 1.6,
          height: 1.2,
        ),
        reading: f.serif(
          19,
          FontWeight.w500,
          color: c.inkReading,
          height: 1.62,
        ),
        quote: f.serif(
          18,
          FontWeight.w500,
          color: c.inkQuote,
          height: 1.3,
        ),
        stat: f.serif(26, FontWeight.w600, height: 1.05),
        buttonSmall: f.sans(12, FontWeight.w700, color: c.sage),
      ),
    ],
  );
}

/// Shorthand access to the theme from widgets.
extension ThemeContext on BuildContext {
  TextTheme get text => Theme.of(this).textTheme;
  AppTextStyles get textStyles => AppTextStyles.of(this);

  /// The colours of the current (light or dark) theme.
  AppPalette get colors {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ?? AppPalette.of(theme.brightness);
  }
}
