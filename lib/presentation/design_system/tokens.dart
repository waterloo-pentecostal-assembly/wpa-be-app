import 'package:material_ui/material_ui.dart';

/// Look-and-feel tokens for the "sage & paper" design (Figma: *Modernize
/// Bible Engagement App*). REPLACE on redesign.
abstract final class AppColors {
  // Core palette (Figma CSS variables).
  /// Primary text (`--ink`).
  static const ink = Color(0xff1c2b27);

  /// Secondary text (`--ink-soft`).
  static const inkSoft = Color(0xff68716d);

  /// Tertiary text / inactive icons.
  static const inkFaint = Color(0xff8a9390);

  /// Reading text (slightly softer than [ink]).
  static const inkReading = Color(0xff26332f);

  /// App background (`--paper`).
  static const paper = Color(0xfff7f5ef);

  /// Cards, sheets, inputs (`--surface`).
  static const surface = Color(0xffffffff);

  /// Brand / primary (`--sage`).
  static const sage = Color(0xff3e6b60);

  /// Pressed primary, dark hero cards (`--sage-dark`).
  static const sageDark = Color(0xff1b3b33);

  /// Darkest end of hero gradients.
  static const sageDeep = Color(0xff0b241d);

  /// Highlight on dark sage gradients.
  static const sageGlow = Color(0xff527d70);

  /// Selected nav pill, avatar fill (`--sage-soft`).
  static const sageSoft = Color(0xffdce9e3);

  /// Icon tiles, selected rows (`--sage-pale`).
  static const sagePale = Color(0xffeef4f0);

  /// Border of completed / selected sage surfaces.
  static const sageLine = Color(0xffb8cec1);

  /// Warm accent (`--amber`).
  static const amber = Color(0xffb87936);

  /// Warm accent text on [amberPale].
  static const amberDeep = Color(0xff946025);

  /// Warm tint (`--amber-pale`): saved verses, prayer feature, badges.
  static const amberPale = Color(0xfff5eadb);

  /// Border of [amberPale] cards (like [sageLine] for [sagePale]).
  static const amberLine = Color(0xffe5cfb3);

  /// Hairlines and card borders (`--line`).
  static const line = Color(0xffdedfd8);

  /// Input borders.
  static const inputLine = Color(0xffd5dcd8);

  /// Muted lavender / blue accents (avatars, admin queue kinds).
  static const lavender = Color(0xffe9e1ef);
  static const lavenderDeep = Color(0xff6a5675);
  static const mist = Color(0xffdce8e2);
  static const mistDeep = Color(0xff456b75);
  static const slate = Color(0xff6d8ea5);

  // Status.
  static const success = Color(0xff3e8a5f);
  static const error = Color(0xffb3402f);
  static const errorPale = Color(0xfffbeae6);
  static const warning = Color(0xffb87936);

  /// Day tab colours by status.
  static const dayCompleted = sagePale;
  static const dayLate = amberPale;
  static const dayNeutral = surface;

  /// Image placeholders and skeletons.
  static const placeholder = Color(0xffe6e8e1);
}

/// Shadows from the design (`--shadow`, `--shadow-soft`).
abstract final class AppShadows {
  static const soft = [
    BoxShadow(
      color: Color(0x121b3b33),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
  static const raised = [
    BoxShadow(
      color: Color(0x1a1b3b33),
      blurRadius: 36,
      offset: Offset(0, 12),
    ),
  ];
}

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
