import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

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

  /// The theme's styles, or the app defaults when the ambient theme has none
  /// (e.g. a bare `MaterialApp` in tests).
  static AppTextStyles of(BuildContext context) =>
      Theme.of(context).extension<AppTextStyles>() ?? _defaults;

  static final AppTextStyles _defaults =
      buildAppTheme().extension<AppTextStyles>()!;

  @override
  AppTextStyles copyWith() => this;

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) => this;
}

TextStyle _sans(
  double size,
  FontWeight weight, {
  Color color = AppColors.ink,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: kSansFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

TextStyle _serif(
  double size,
  FontWeight weight, {
  Color color = AppColors.ink,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: kSerifFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

/// Text roles. Serif (Newsreader) for display/headline/titleLarge, sans
/// (DM Sans) for everything else.
TextTheme _textTheme() => TextTheme(
      displayLarge: _serif(44, FontWeight.w600, height: 1.0, spacing: -1.1),
      displayMedium: _serif(38, FontWeight.w600, height: 1.02, spacing: -0.9),
      displaySmall: _serif(34, FontWeight.w600, height: 1.05, spacing: -0.8),
      headlineLarge: _serif(32, FontWeight.w600, height: 1.08, spacing: -0.8),
      headlineMedium: _serif(28, FontWeight.w600, height: 1.1, spacing: -0.5),
      headlineSmall: _serif(25, FontWeight.w600, height: 1.15, spacing: -0.4),
      titleLarge: _serif(21, FontWeight.w600, height: 1.2, spacing: -0.2),
      titleMedium: _sans(16, FontWeight.w600, height: 1.3),
      titleSmall: _sans(14, FontWeight.w600, height: 1.3),
      labelLarge: _sans(14, FontWeight.w600, height: 1.25),
      labelMedium: _sans(13, FontWeight.w600, height: 1.25),
      labelSmall:
          _sans(11, FontWeight.w500, color: AppColors.inkSoft, height: 1.3),
      bodyLarge: _sans(16, FontWeight.w400, height: 1.5),
      bodyMedium: _sans(14, FontWeight.w400, height: 1.45),
      bodySmall:
          _sans(12, FontWeight.w400, color: AppColors.inkSoft, height: 1.4),
    );

/// Material 3 theme for the sage & paper design. REPLACE on redesign.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.sage,
    primary: AppColors.sage,
    onPrimary: Colors.white,
    primaryContainer: AppColors.sageSoft,
    onPrimaryContainer: AppColors.sageDark,
    secondary: AppColors.amber,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.amberPale,
    onSecondaryContainer: AppColors.amberDeep,
    tertiary: AppColors.sageDark,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.paper,
    surfaceContainer: AppColors.sagePale,
    surfaceContainerHigh: AppColors.sagePale,
    surfaceContainerHighest: AppColors.sageSoft,
    outline: AppColors.inputLine,
    outlineVariant: AppColors.line,
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorPale,
    surfaceTint: Colors.transparent,
  );
  final text = _textTheme();
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.lg),
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
    borderSide: const BorderSide(color: AppColors.inputLine),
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
    scaffoldBackgroundColor: AppColors.paper,
    canvasColor: AppColors.paper,
    splashFactory: InkSparkle.splashFactory,
    highlightColor: AppColors.sage.withValues(alpha: 0.04),
    splashColor: AppColors.sage.withValues(alpha: 0.08),
    iconTheme: const IconThemeData(color: AppColors.ink, size: AppSizes.icon),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      space: 1,
      thickness: 1,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.sage,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.sage.withValues(alpha: 0.25),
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
        foregroundColor: AppColors.sage,
        backgroundColor: AppColors.surface,
        minimumSize: const Size(64, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        side: const BorderSide(color: AppColors.line),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.sage,
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.sage,
        elevation: 0,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.ink),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.sage,
      foregroundColor: Colors.white,
      elevation: 2,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: _sans(15, FontWeight.w400, color: AppColors.inkFaint),
      labelStyle: _sans(14, FontWeight.w500, color: AppColors.inkSoft),
      floatingLabelStyle: _sans(14, FontWeight.w600, color: AppColors.sage),
      helperStyle: text.bodySmall,
      errorStyle: _sans(12, FontWeight.w500, color: AppColors.error),
      prefixIconColor: AppColors.inkSoft,
      suffixIconColor: AppColors.inkSoft,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      disabledBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.sage, width: 1.5),
      ),
      errorBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.sage,
      selectionColor: AppColors.sageSoft,
      selectionHandleColor: AppColors.sage,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.sage,
      disabledColor: AppColors.sagePale,
      checkmarkColor: Colors.white,
      deleteIconColor: AppColors.sage,
      side: const BorderSide(color: AppColors.line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      // Plain styles: ChoiceChip doesn't resolve a WidgetStateTextStyle
      // here, which dropped the font. Selected chips use the secondary style.
      labelStyle: _sans(13, FontWeight.w600, color: AppColors.inkSoft),
      secondaryLabelStyle: _sans(13, FontWeight.w600, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: _serif(23, FontWeight.w600, height: 1.15),
      contentTextStyle:
          _sans(14, FontWeight.w400, color: AppColors.inkSoft, height: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.paper,
      showDragHandle: true,
      dragHandleColor: AppColors.inputLine,
      constraints: BoxConstraints(maxWidth: 720),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: AppColors.sageDark.withValues(alpha: 0.25),
      textStyle: _sans(14, FontWeight.w500),
      labelTextStyle: WidgetStatePropertyAll(_sans(14, FontWeight.w500)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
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
      backgroundColor: AppColors.sageDark,
      contentTextStyle: _sans(14, FontWeight.w500, color: Colors.white),
      actionTextColor: AppColors.sageSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.sageDark,
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      textStyle: _sans(12, FontWeight.w500, color: Colors.white),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.ink,
      unselectedLabelColor: AppColors.inkSoft,
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge,
      dividerColor: Colors.transparent,
      indicatorColor: AppColors.sage,
      indicatorSize: TabBarIndicatorSize.label,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      tabAlignment: TabAlignment.start,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.sage,
      textColor: AppColors.ink,
      titleTextStyle: text.titleSmall,
      subtitleTextStyle: text.bodySmall,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.sage,
      linearTrackColor: AppColors.sageSoft,
      circularTrackColor: Colors.transparent,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.sage,
      inactiveTrackColor: AppColors.sageSoft,
      thumbColor: AppColors.sage,
      overlayColor: AppColors.sage.withValues(alpha: 0.12),
      secondaryActiveTrackColor: AppColors.sageLine,
      trackHeight: 4,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: selected(AppColors.sage, AppColors.inputLine),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: selected(AppColors.sage, Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: const BorderSide(color: AppColors.inputLine, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: selected(AppColors.sage, AppColors.inkFaint),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xfffaf9f5),
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      indicatorColor: AppColors.sageSoft,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      elevation: 0,
      height: 70,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 22,
          color: s.contains(WidgetState.selected)
              ? AppColors.sage
              : AppColors.inkFaint,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => _sans(
          12,
          FontWeight.w600,
          color: s.contains(WidgetState.selected)
              ? AppColors.sage
              : AppColors.inkFaint,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: const Color(0xfffaf9f5),
      indicatorColor: AppColors.sageSoft,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      useIndicator: true,
      minWidth: 88,
      minExtendedWidth: 232,
      groupAlignment: -0.85,
      selectedIconTheme: const IconThemeData(color: AppColors.sage, size: 22),
      unselectedIconTheme:
          const IconThemeData(color: AppColors.inkFaint, size: 22),
      selectedLabelTextStyle: _sans(13, FontWeight.w700, color: AppColors.sage),
      unselectedLabelTextStyle:
          _sans(13, FontWeight.w600, color: AppColors.inkFaint),
    ),
    extensions: [
      AppTextStyles(
        input: _sans(15, FontWeight.w500, height: 1.4),
        muted: _sans(14, FontWeight.w400, color: AppColors.inkSoft),
        link: _sans(14, FontWeight.w600, color: AppColors.sage),
        hint: _sans(15, FontWeight.w400, color: AppColors.inkFaint),
        verseNumber: _sans(11, FontWeight.w700, color: AppColors.sage),
        authButton: _sans(15, FontWeight.w600, color: Colors.white),
        eyebrow: _sans(
          11,
          FontWeight.w700,
          color: AppColors.sage,
          spacing: 1.6,
          height: 1.2,
        ),
        reading: _serif(
          19,
          FontWeight.w500,
          color: AppColors.inkReading,
          height: 1.62,
        ),
        quote: _serif(
          18,
          FontWeight.w500,
          color: const Color(0xff35413f),
          height: 1.3,
        ),
        stat: _serif(26, FontWeight.w600, height: 1.05),
        buttonSmall: _sans(12, FontWeight.w700, color: AppColors.sage),
      ),
    ],
  );
}

/// Shorthand access to the theme from widgets.
extension ThemeContext on BuildContext {
  TextTheme get text => Theme.of(this).textTheme;
  AppTextStyles get textStyles => AppTextStyles.of(this);
}
