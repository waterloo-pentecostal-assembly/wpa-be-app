import 'package:wpa_app/application/feature_flags/feature_flags_cubit.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';

import 'fakes.dart';

/// An app version newer than any `min_app_version` used in tests, so a
/// minimum never turns a feature off by accident.
const kTestAppVersion = '99.0.0';

/// An app-scope [FeatureFlagsCubit] for widget tests: [enabled] features (all
/// by default) are on for [user] (a default user when not given).
FeatureFlagsCubit featureFlagsCubitFor({
  LocalUser? user,
  Iterable<Feature> enabled = Feature.values,
  String appVersion = kTestAppVersion,
  Map<Feature, bool> overrides = const {},
}) =>
    FeatureFlagsCubit(
      repository: FakeFeatureFlagsRepository(flagsOn(enabled)),
      session: FakeSession(user ?? buildUser()),
      appVersion: appVersion,
      overrides: overrides,
    );
