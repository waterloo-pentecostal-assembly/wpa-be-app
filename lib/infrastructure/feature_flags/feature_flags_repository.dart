import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/feature_flags/entities.dart';
import '../../domain/feature_flags/interfaces.dart';
import '../../domain/feature_flags/policies.dart';
import '../common/firestore_data.dart';

/// Parses `feature_flags/{key}`. `enabled` is required;
/// `rollout_percentage` (0 to 100), `user_ids` and `admins` default to
/// nobody; `blocked_user_ids` defaults to nobody and `min_app_version` to
/// any version. Anything else (e.g. `description`, bookkeeping) is ignored.
///
/// Fails closed: a value that could give the feature to more users than the
/// admin meant (a percentage out of range, a malformed `min_app_version`, a
/// `blocked_user_ids` that isn't a list) throws a [FormatException], so the
/// document is skipped and the feature keeps its default.
FeatureFlag parseFeatureFlag(DocumentSnapshot doc) {
  final data = dataOf(doc);
  final percentage = data.optionalInt('rollout_percentage');
  if (percentage < 0 || percentage > 100) {
    throw FormatException('rollout_percentage out of range: $percentage');
  }
  final blocked = data['blocked_user_ids'];
  if (blocked != null && blocked is! List) {
    throw FormatException(
        'blocked_user_ids is ${blocked.runtimeType}, expected a list');
  }
  return FeatureFlag(
    key: doc.id,
    enabled: data.require<bool>('enabled'),
    rolloutPercentage: percentage,
    userIds: data.stringList('user_ids').toSet(),
    admins: data.optional('admins', false),
    blockedUserIds: data.stringList('blocked_user_ids').toSet(),
    minAppVersion: _minAppVersion(data['min_app_version']),
  );
}

/// `min_app_version`: missing or blank is null (any version); anything else
/// must be a version string (`parseVersion`).
String? _minAppVersion(Object? value) {
  if (value == null) return null;
  if (value is! String) {
    throw FormatException(
        'min_app_version is ${value.runtimeType}, expected a string');
  }
  final version = value.trim();
  if (version.isEmpty) return null;
  if (parseVersion(version) == null) {
    throw FormatException('min_app_version is not a version: "$value"');
  }
  return version;
}

/// [IFeatureFlagsRepository] on the `feature_flags` collection (one document
/// per flag, written by the admin portal).
class FeatureFlagsRepository implements IFeatureFlagsRepository {
  FeatureFlagsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<Map<String, FeatureFlag>> watchFlags() => _firestore
          .collection('feature_flags')
          .snapshots()
          .asyncMap((snapshot) async {
        final flags =
            await parseAllSkippingInvalid(snapshot.docs, parseFeatureFlag);
        return {for (final flag in flags) flag.key: flag};
      });
}
