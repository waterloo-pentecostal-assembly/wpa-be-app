import 'entities.dart';

/// The user's appearance choices, stored on the device (not per account), so
/// they apply before sign in and are read synchronously at start-up.
abstract class IAppearanceSettings {
  /// The saved mode, or [AppearanceMode.system] when none is saved.
  AppearanceMode get mode;

  Future<void> setMode(AppearanceMode mode);

  /// The Bible reader's saved text size (one of `kReadingTextScales`), or
  /// the default.
  double get readingTextScale;

  Future<void> setReadingTextScale(double scale);

  /// The Bible reader's saved line spacing, or
  /// [ReadingLineSpacing.standard].
  ReadingLineSpacing get readingLineSpacing;

  Future<void> setReadingLineSpacing(ReadingLineSpacing spacing);
}
