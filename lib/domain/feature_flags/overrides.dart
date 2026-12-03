import 'features.dart';

/// Parses build-time feature overrides for development and QA, e.g.
/// `devotionals=off,other=on` (from `--dart-define=FEATURE_OVERRIDES=...`).
///
/// Comma-separated `<key>=<value>` entries, where the value is `on`, `off`,
/// `true`, `false`, `1` or `0`. Keys and values are case-insensitive and
/// trimmed. An entry with an unknown key or a malformed entry is ignored on
/// its own, so a typo affects only that entry. A later entry for the same
/// feature wins.
///
/// An override beats the remote flag (see `isFeatureEnabled`). The app
/// ignores overrides in the prod flavour (`lib/app/injection.dart`).
Map<Feature, bool> parseFeatureOverrides(String raw) {
  final byKey = {for (final f in Feature.values) f.key.toLowerCase(): f};
  final overrides = <Feature, bool>{};
  for (final entry in raw.split(',')) {
    final parts = entry.split('=');
    if (parts.length != 2) continue;
    final feature = byKey[parts[0].trim().toLowerCase()];
    final value = _overrideValues[parts[1].trim().toLowerCase()];
    if (feature == null || value == null) continue;
    overrides[feature] = value;
  }
  return overrides;
}

const _overrideValues = {
  'on': true,
  'true': true,
  '1': true,
  'off': false,
  'false': false,
  '0': false,
};
