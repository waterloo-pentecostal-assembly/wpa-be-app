/// Text sizes of the Bible reader, smallest first, as multiples of the
/// reading style's size (19 px). Applied on top of the device's own text
/// size setting.
const kReadingTextScales = [0.85, 1.0, 1.15, 1.3, 1.5, 1.75];

/// The reading style's own size.
const kDefaultReadingTextScale = 1.0;

/// [scale] if it is one of [kReadingTextScales], else the default (a value
/// saved by another version of the app, or nothing saved).
double normalizeReadingTextScale(double? scale) =>
    kReadingTextScales.contains(scale) ? scale! : kDefaultReadingTextScale;

/// The text size [steps] steps from [scale] (negative is smaller), stopping
/// at the smallest and largest.
double stepReadingTextScale(double scale, int steps) {
  final index = kReadingTextScales.indexOf(normalizeReadingTextScale(scale));
  final next = (index + steps).clamp(0, kReadingTextScales.length - 1);
  return kReadingTextScales[next];
}
