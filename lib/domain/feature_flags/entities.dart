import 'package:equatable/equatable.dart';

/// A feature gate as configured by admins in `feature_flags/{key}`.
///
/// A signed-in user sees the feature when the flag is [enabled], the app is
/// at least [minAppVersion], the user isn't in [blockedUserIds], and the user
/// is in at least one audience: an admin (with [admins]), listed in
/// [userIds], or in the first [rolloutPercentage] percent of users. 100
/// percent releases the feature to everyone. See `isFeatureEnabled` for the
/// exact order.
class FeatureFlag extends Equatable {
  const FeatureFlag({
    required this.key,
    this.enabled = false,
    this.rolloutPercentage = 0,
    this.userIds = const {},
    this.admins = false,
    this.blockedUserIds = const {},
    this.minAppVersion,
  }) : assert(rolloutPercentage >= 0 && rolloutPercentage <= 100);

  /// The document id, e.g. `devotionals`. Matches a `Feature.key`.
  final String key;

  /// Master switch: when false the feature is off for everyone.
  final bool enabled;

  /// Share of users (0 to 100) who get the feature. Users are bucketed by a
  /// stable hash of the flag key and their uid, so raising the percentage
  /// only ever adds users.
  final int rolloutPercentage;

  /// Users who get the feature whatever the percentage (testers, staff).
  final Set<String> userIds;

  /// Whether every admin gets the feature.
  final bool admins;

  /// Users who never get the feature, even when listed in [userIds] or
  /// admins.
  final Set<String> blockedUserIds;

  /// The oldest app version (dotted numbers, e.g. `3.2.0`) that gets the
  /// feature; older builds never do, whatever the audience. Null: any
  /// version. Always a valid version (see `parseVersion`): the repository
  /// rejects a document with a malformed one.
  final String? minAppVersion;

  @override
  List<Object?> get props => [
        key,
        enabled,
        rolloutPercentage,
        userIds,
        admins,
        blockedUserIds,
        minAppVersion,
      ];
}
