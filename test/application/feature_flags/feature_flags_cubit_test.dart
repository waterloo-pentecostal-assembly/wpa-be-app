import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/feature_flags/feature_flags_cubit.dart';
import 'package:wpa_app/domain/feature_flags/entities.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';

import '../../helpers/fakes.dart';
import '../../helpers/feature_flags.dart';

void main() {
  const feature = Feature.devotionals;
  late FakeFeatureFlagsRepository repository;
  late FakeSession session;

  FeatureFlagsCubit build({
    String appVersion = kTestAppVersion,
    Map<Feature, bool> overrides = const {},
  }) {
    final cubit = FeatureFlagsCubit(
      repository: repository,
      session: session,
      appVersion: appVersion,
      overrides: overrides,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    repository = FakeFeatureFlagsRepository(flagsOn([feature]));
    session = FakeSession(buildUser());
    addTearDown(session.dispose);
  });

  test('has the defaults until the flags are read', () async {
    final cubit = build();
    expect(cubit.state.isLoaded, isFalse);
    expect(cubit.state.isEnabled(feature), feature.defaultEnabled);

    await pumpEventQueue();
    expect(cubit.state.isLoaded, isTrue);
    expect(cubit.state.isEnabled(feature), isTrue);
  });

  test('applies an admin change without restarting', () async {
    final cubit = build();
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isTrue);

    repository.emit({
      feature.key: const FeatureFlag(key: 'devotionals', enabled: false),
    });
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isFalse);
  });

  test('reads flags only while someone is signed in', () async {
    session.user = null;
    final cubit = build();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 0);
    expect(cubit.state.isEnabled(feature), isFalse);

    session.user = buildUser();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 1);
    expect(cubit.state.isEnabled(feature), isTrue);

    session.user = null;
    expect(cubit.state, const FeatureFlagsState(appVersion: kTestAppVersion));
    // A cancelled listener no longer updates the state.
    repository.emit(flagsOn([feature]));
    await pumpEventQueue();
    expect(cubit.state.isLoaded, isFalse);

    session.user = buildUser(id: 'user-2');
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 2);
    expect(cubit.state.user?.id, 'user-2');
  });

  test('re-evaluates when the user changes, without reading again', () async {
    repository.flags = {
      feature.key:
          const FeatureFlag(key: 'devotionals', enabled: true, admins: true),
    };
    final cubit = build();
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isFalse);

    session.user = buildUser(isAdmin: true);
    expect(cubit.state.isEnabled(feature), isTrue);
    expect(repository.callCount('watchFlags'), 1);
  });

  test('a read failure leaves every feature at its default', () async {
    repository.failOn('watchFlags');
    final cubit = build();
    await pumpEventQueue();

    expect(cubit.state.isLoaded, isTrue);
    expect(cubit.state.isEnabled(feature), feature.defaultEnabled);
  });

  test(
      'keeps the last flags after a stream error and resubscribes on the '
      'next signed-in session event', () async {
    final cubit = build();
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isTrue);
    expect(repository.callCount('watchFlags'), 1);

    repository.emitError();
    await pumpEventQueue();
    expect(cubit.state.isLoaded, isTrue);
    expect(cubit.state.isEnabled(feature), isTrue, reason: 'last flags kept');
    // The failed listener is gone: it no longer updates the state, and
    // nothing retries on its own.
    repository.emit({});
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isTrue);
    expect(repository.callCount('watchFlags'), 1);

    // The next session event with a user subscribes again.
    session.user = buildUser(isAdmin: true);
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 2);
    expect(cubit.state.isEnabled(feature), isFalse, reason: 'fresh flags');
    repository.emit(flagsOn([feature]));
    await pumpEventQueue();
    expect(cubit.state.isEnabled(feature), isTrue);

    // Further session events reuse the healthy listener.
    session.user = buildUser();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 2);
  });

  test('retries after a failure on subscribe, once per session event',
      () async {
    repository.failOn('watchFlags');
    final cubit = build();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 1);
    expect(cubit.state.isLoaded, isTrue);

    session.user = buildUser();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 2);

    repository.succeedOn('watchFlags');
    session.user = buildUser();
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 3);
    expect(cubit.state.isEnabled(feature), isTrue);
  });

  test('a signed-out event after an error does not resubscribe', () async {
    final cubit = build();
    await pumpEventQueue();
    repository.emitError();
    await pumpEventQueue();

    session.user = null;
    await pumpEventQueue();
    expect(repository.callCount('watchFlags'), 1);
    expect(cubit.state.isEnabled(feature), feature.defaultEnabled);
  });

  test('sign-out resets to defaults but keeps the version and overrides',
      () async {
    const overrides = {Feature.devotionals: false};
    final cubit = build(appVersion: '3.2.0', overrides: overrides);
    await pumpEventQueue();
    expect(cubit.state.flags, isNotEmpty);
    expect(cubit.state.isEnabled(feature), isFalse, reason: 'overridden');

    session.user = null;
    expect(
      cubit.state,
      const FeatureFlagsState(appVersion: '3.2.0', overrides: overrides),
    );
  });

  test('evaluates the minimum version against the app version', () async {
    repository.flags = {
      feature.key: const FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 100,
        minAppVersion: '3.2.0',
      ),
    };
    final old = build(appVersion: '3.1.9');
    final current = build(appVersion: '3.2.0+12');
    await pumpEventQueue();

    expect(old.state.isEnabled(feature), isFalse);
    expect(current.state.isEnabled(feature), isTrue);
  });

  test('an override beats the remote flag', () async {
    final cubit = build(overrides: const {Feature.devotionals: false});
    await pumpEventQueue();
    expect(cubit.state.flags[feature.key]?.enabled, isTrue);
    expect(cubit.state.isEnabled(feature), isFalse);
  });
}
