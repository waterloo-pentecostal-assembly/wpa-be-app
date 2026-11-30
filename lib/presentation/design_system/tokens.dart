// Sizes, spacing, radii and durations for the "sage & paper" design.
// Colours and shadows are in `palette.dart` (read them with
// `context.colors`), because they change with the light / dark theme.
// REPLACE on redesign.

abstract final class AppSpacing {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 30.0;
  static const xxxl = 40.0;

  /// Padding around page headers.
  static const heading = 16.0;

  /// Horizontal page gutter by layout: phone, tablet, wide.
  static const gutterCompact = 20.0;
  static const gutterMedium = 32.0;
  static const gutterExpanded = 40.0;

  /// Gap between the columns of a two-column page.
  static const columnGap = 28.0;
}

abstract final class AppRadii {
  static const xs = 6.0;
  static const sm = 10.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 26.0;
  static const pill = 999.0;
}

abstract final class AppDurations {
  static const fast = Duration(milliseconds: 200);
  static const fade = Duration(milliseconds: 350);
  static const enter = Duration(milliseconds: 550);
  static const toast = Duration(seconds: 3);
  static const banner = Duration(milliseconds: 400);
}

abstract final class AppSizes {
  static const pastSeriesTileWidth = 250.0;
  static const pastSeriesTileHeight = 140.0;
  static const linkButtonWidth = 100.0;
  static const contentRowHeight = 72.0;

  /// Minimum height of a card on the all Bible series page.
  static const seriesListCardHeight = 104.0;

  /// Day cards in series detail (height scaled by the text scaler).
  static const dayTabHeight = 90.0;
  static const dayTabWidth = 66.0;
  static const adminTileHeight = 132.0;
  static const adminTileWidth = 220.0;
  static const adminIcon = 22.0;
  static const icon = 24.0;
  static const iconTile = 42.0;
  static const avatarSmall = 28.0;
  static const avatar = 36.0;
  static const profilePhoto = 96.0;

  /// Round icon buttons in headers (back, add, menu).
  static const headerButton = 42.0;

  /// Minimum height of the primary button.
  static const primaryButtonHeight = 52.0;

  /// Width at which pages switch to two columns (content width, not window).
  static const twoColumnBreakpoint = 680.0;
}

/// Asset locations.
abstract final class AppAssets {
  static const logo = 'assets/images/wpa-logo.png';
  static const profilePlaceholder =
      'assets/images/person-placeholder-image.png';
}
