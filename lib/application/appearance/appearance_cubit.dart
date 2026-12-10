import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/appearance/entities.dart';
import '../../domain/appearance/interfaces.dart';
import '../../domain/appearance/rules.dart';
import '../../domain/common/error_reporting.dart';

class AppearanceState extends Equatable {
  const AppearanceState({
    this.mode = AppearanceMode.system,
    this.readingTextScale = kDefaultReadingTextScale,
    this.readingLineSpacing = ReadingLineSpacing.standard,
  });

  final AppearanceMode mode;

  /// The Bible reader's text size, one of [kReadingTextScales].
  final double readingTextScale;

  /// The Bible reader's line spacing.
  final ReadingLineSpacing readingLineSpacing;

  bool get canEnlargeReadingText => readingTextScale < kReadingTextScales.last;
  bool get canShrinkReadingText => readingTextScale > kReadingTextScales.first;

  /// Whether the reader uses its default size and spacing.
  bool get isDefaultReading =>
      readingTextScale == kDefaultReadingTextScale &&
      readingLineSpacing == ReadingLineSpacing.standard;

  AppearanceState copyWith({
    AppearanceMode? mode,
    double? readingTextScale,
    ReadingLineSpacing? readingLineSpacing,
  }) =>
      AppearanceState(
        mode: mode ?? this.mode,
        readingTextScale: readingTextScale ?? this.readingTextScale,
        readingLineSpacing: readingLineSpacing ?? this.readingLineSpacing,
      );

  @override
  List<Object?> get props => [mode, readingTextScale, readingLineSpacing];
}

/// App-scope: the light / dark / system choice and the Bible reader's text
/// size and line spacing. The root widget maps the mode to
/// `MaterialApp.themeMode`; the profile page changes it. The reader reads
/// and changes the reading settings.
///
/// Every change applies at once, then is saved. A failed save keeps the
/// choice for this session (the next launch starts with the previous one).
class AppearanceCubit extends Cubit<AppearanceState> {
  AppearanceCubit(this._settings)
      : super(AppearanceState(
          mode: _settings.mode,
          readingTextScale: normalizeReadingTextScale(
            _settings.readingTextScale,
          ),
          readingLineSpacing: _settings.readingLineSpacing,
        ));

  final IAppearanceSettings _settings;

  Future<void> setMode(AppearanceMode mode) async {
    if (mode == state.mode) return;
    emit(state.copyWith(mode: mode));
    await _save(() => _settings.setMode(mode));
  }

  /// Sets the reader's text size; values not in [kReadingTextScales] become
  /// the default.
  Future<void> setReadingTextScale(double scale) async {
    final next = normalizeReadingTextScale(scale);
    if (next == state.readingTextScale) return;
    emit(state.copyWith(readingTextScale: next));
    await _save(() => _settings.setReadingTextScale(next));
  }

  /// One size up (A+), up to the largest.
  Future<void> enlargeReadingText() =>
      setReadingTextScale(stepReadingTextScale(state.readingTextScale, 1));

  /// One size down (A−), down to the smallest.
  Future<void> shrinkReadingText() =>
      setReadingTextScale(stepReadingTextScale(state.readingTextScale, -1));

  Future<void> setReadingLineSpacing(ReadingLineSpacing spacing) async {
    if (spacing == state.readingLineSpacing) return;
    emit(state.copyWith(readingLineSpacing: spacing));
    await _save(() => _settings.setReadingLineSpacing(spacing));
  }

  /// Back to the default size and spacing.
  Future<void> resetReading() async {
    await setReadingTextScale(kDefaultReadingTextScale);
    await setReadingLineSpacing(ReadingLineSpacing.standard);
  }

  Future<void> _save(Future<void> Function() write) async {
    try {
      await write();
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
    }
  }
}
