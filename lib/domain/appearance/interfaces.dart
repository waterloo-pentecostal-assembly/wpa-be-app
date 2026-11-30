import 'entities.dart';

/// The user's appearance choice, stored on the device (not per account), so
/// it applies before sign in and is read synchronously at start-up.
abstract class IAppearanceSettings {
  /// The saved mode, or [AppearanceMode.system] when none is saved.
  AppearanceMode get mode;

  Future<void> setMode(AppearanceMode mode);
}
