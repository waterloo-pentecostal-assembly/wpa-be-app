import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/appearance/entities.dart';
import '../../domain/appearance/interfaces.dart';

/// [IAppearanceSettings] in shared preferences (NSUserDefaults /
/// SharedPreferences), read from an in-memory cache so start-up needs no
/// await.
class AppearanceSettingsStore implements IAppearanceSettings {
  AppearanceSettingsStore(this._prefs);

  /// Preferences key. The value is an [AppearanceMode] name.
  static const key = 'appearance_mode';

  final SharedPreferencesWithCache _prefs;

  /// Opens the store with its value cached.
  static Future<AppearanceSettingsStore> open() async =>
      AppearanceSettingsStore(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: {key},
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
}

/// [IAppearanceSettings] that is not saved: the fallback when shared
/// preferences cannot be opened, and a test double.
class InMemoryAppearanceSettings implements IAppearanceSettings {
  InMemoryAppearanceSettings([this.mode = AppearanceMode.system]);

  @override
  AppearanceMode mode;

  @override
  Future<void> setMode(AppearanceMode mode) async => this.mode = mode;
}
