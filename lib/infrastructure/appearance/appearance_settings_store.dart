import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/appearance/entities.dart';
import '../../domain/appearance/interfaces.dart';
import '../../domain/appearance/rules.dart';

/// [IAppearanceSettings] in shared preferences (NSUserDefaults /
/// SharedPreferences), read from an in-memory cache so start-up needs no
/// await.
class AppearanceSettingsStore implements IAppearanceSettings {
  AppearanceSettingsStore(this._prefs);

  /// Preferences key. The value is an [AppearanceMode] name.
  static const key = 'appearance_mode';

  /// Preferences key. The value is one of `kReadingTextScales`.
  static const readingTextScaleKey = 'reading_text_scale';

  /// Preferences key. The value is a [ReadingLineSpacing] name.
  static const readingLineSpacingKey = 'reading_line_spacing';

  final SharedPreferencesWithCache _prefs;

  /// Opens the store with its values cached.
  static Future<AppearanceSettingsStore> open() async =>
      AppearanceSettingsStore(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: {key, readingTextScaleKey, readingLineSpacingKey},
          ),
        ),
      );

  @override
  AppearanceMode get mode {
    final name = _prefs.getString(key);
    return AppearanceMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => AppearanceMode.system,
    );
  }

  @override
  Future<void> setMode(AppearanceMode mode) => _prefs.setString(key, mode.name);

  @override
  double get readingTextScale =>
      normalizeReadingTextScale(_prefs.getDouble(readingTextScaleKey));

  @override
  Future<void> setReadingTextScale(double scale) =>
      _prefs.setDouble(readingTextScaleKey, normalizeReadingTextScale(scale));

  @override
  ReadingLineSpacing get readingLineSpacing {
    final name = _prefs.getString(readingLineSpacingKey);
    return ReadingLineSpacing.values.firstWhere(
      (s) => s.name == name,
      orElse: () => ReadingLineSpacing.standard,
    );
  }

  @override
  Future<void> setReadingLineSpacing(ReadingLineSpacing spacing) =>
      _prefs.setString(readingLineSpacingKey, spacing.name);
}

/// [IAppearanceSettings] that is not saved: the fallback when shared
/// preferences cannot be opened, and a test double.
class InMemoryAppearanceSettings implements IAppearanceSettings {
  InMemoryAppearanceSettings([
    this.mode = AppearanceMode.system,
    this.readingTextScale = kDefaultReadingTextScale,
    this.readingLineSpacing = ReadingLineSpacing.standard,
  ]);

  @override
  AppearanceMode mode;

  @override
  double readingTextScale;

  @override
  ReadingLineSpacing readingLineSpacing;

  @override
  Future<void> setMode(AppearanceMode mode) async => this.mode = mode;

  @override
  Future<void> setReadingTextScale(double scale) async =>
      readingTextScale = normalizeReadingTextScale(scale);

  @override
  Future<void> setReadingLineSpacing(ReadingLineSpacing spacing) async =>
      readingLineSpacing = spacing;
}
