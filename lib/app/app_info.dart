/// Build information.
abstract final class AppInfo {
  /// Shown on the profile screen. Pass `--dart-define=APP_VERSION=x.y.z` in
  /// release builds (see README); the default must match `pubspec.yaml`.
  static const version =
      String.fromEnvironment('APP_VERSION', defaultValue: '4.0.0');

  /// Feature overrides for development and QA, e.g.
  /// `--dart-define=FEATURE_OVERRIDES=devotionals=on` (format:
  /// `parseFeatureOverrides`). Ignored in the prod flavour
  /// (`featureOverridesFor` in `injection.dart`).
  static const featureOverrides = String.fromEnvironment('FEATURE_OVERRIDES');
}
