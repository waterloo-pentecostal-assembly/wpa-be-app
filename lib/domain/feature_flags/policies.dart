import 'dart:convert';

import '../authentication/entities.dart';
import 'entities.dart';
import 'features.dart';

/// Whether [user] gets [feature], given its [flag] (null: no usable
/// document) and the running [appVersion] (e.g. `AppInfo.version`).
///
/// The first matching step wins:
///
/// 1. [overrides] has [feature] (build-time override, never in prod): that
///    value.
/// 2. No usable flag (missing, malformed or not loaded yet):
///    [Feature.defaultEnabled].
/// 3. Signed out: off.
/// 4. [FeatureFlag.enabled] is false (the off switch): off.
/// 5. [appVersion] is below [FeatureFlag.minAppVersion] (or can't be parsed
///    while a minimum is set; see [meetsMinimumVersion]): off.
/// 6. The user is in [FeatureFlag.blockedUserIds]: off.
/// 7. [FeatureFlag.admins] and the user is an admin: on.
/// 8. The user is in [FeatureFlag.userIds]: on.
/// 9. The user's [rolloutBucket] is below [FeatureFlag.rolloutPercentage]
///    (100: everyone): on. Otherwise off.
///
/// Pure: no I/O, no globals. The admin portal mirrors this order to explain
/// its "Check a user" answers.
bool isFeatureEnabled({
  required Feature feature,
  required FeatureFlag? flag,
  required LocalUser? user,
  required String appVersion,
  Map<Feature, bool> overrides = const {},
}) {
  final override = overrides[feature];
  if (override != null) return override;
  if (flag == null) return feature.defaultEnabled;
  if (user == null) return false;
  if (!flag.enabled) return false;
  if (!meetsMinimumVersion(
    appVersion: appVersion,
    minimumVersion: flag.minAppVersion,
  )) {
    return false;
  }
  if (flag.blockedUserIds.contains(user.id)) return false;
  if (flag.admins && user.isAdmin) return true;
  if (flag.userIds.contains(user.id)) return true;
  return rolloutBucket(flag.key, user.id) < flag.rolloutPercentage;
}

/// The user's stable bucket (0 to 99) for the flag [key].
///
/// FNV-1a (32-bit) over the UTF-8 bytes of `"<key>:<uid>"`, modulo 100.
/// Hashing the key with the uid gives each flag an independent sample of
/// users. The admin portal computes the same value to show who is in a
/// rollout, so this must not change (test vectors in
/// `test/domain/feature_flags_test.dart` and the admin spec).
int rolloutBucket(String key, String uid) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode('$key:$uid')) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash % 100;
}

final _versionPart = RegExp(r'^[0-9]+$');

/// The numeric parts of a dotted [version] (`3.1.0` → `[3, 1, 0]`), or null
/// when it isn't one.
///
/// Surrounding whitespace is trimmed, and anything from the first `+`
/// (build) or `-` (pre-release suffix) is dropped first: `3.2.0+45` and
/// `3.2.0-beta` are both `[3, 2, 0]`. Every remaining part must be digits,
/// so `''`, `3.`, `v3.1` and `3.x` are null. The admin portal validates
/// `min_app_version` with the same rules.
List<int>? parseVersion(String version) {
  var core = version.trim();
  final cut = core.indexOf(RegExp('[+-]'));
  if (cut >= 0) core = core.substring(0, cut);
  if (core.isEmpty) return null;
  final parts = <int>[];
  for (final part in core.split('.')) {
    if (!_versionPart.hasMatch(part)) return null;
    final value = int.tryParse(part);
    if (value == null) return null;
    parts.add(value);
  }
  return parts;
}

/// Whether [appVersion] is at least [minimumVersion] (null: no minimum).
///
/// Versions compare part by part as numbers (`3.10.0` is newer than
/// `3.9.9`), missing parts count as 0 (`3.1` equals `3.1.0`), and build or
/// pre-release suffixes are ignored (see [parseVersion]). Fails closed: with
/// a minimum set, an empty or unparseable [appVersion] (or minimum) is false.
bool meetsMinimumVersion({
  required String appVersion,
  String? minimumVersion,
}) {
  if (minimumVersion == null) return true;
  final app = parseVersion(appVersion);
  final minimum = parseVersion(minimumVersion);
  if (app == null || minimum == null) return false;
  final length = app.length > minimum.length ? app.length : minimum.length;
  for (var i = 0; i < length; i++) {
    final a = i < app.length ? app[i] : 0;
    final m = i < minimum.length ? minimum[i] : 0;
    if (a != m) return a > m;
  }
  return true;
}
