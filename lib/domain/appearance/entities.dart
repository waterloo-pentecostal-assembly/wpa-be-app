/// Which colour theme the app uses.
enum AppearanceMode {
  /// Follow the device's light / dark setting (the default).
  system,
  light,
  dark,
}

/// Space between the lines of the Bible reader.
enum ReadingLineSpacing {
  compact(1.4),

  /// The reading style's own line height (the default).
  standard(1.62),
  relaxed(1.9);

  const ReadingLineSpacing(this.height);

  /// Line height, as a multiple of the font size ([TextStyle.height]).
  final double height;
}
