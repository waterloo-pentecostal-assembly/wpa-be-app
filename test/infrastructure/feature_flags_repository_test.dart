import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/feature_flags/entities.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';
import 'package:wpa_app/domain/feature_flags/policies.dart';
import 'package:wpa_app/infrastructure/feature_flags/feature_flags_repository.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FeatureFlagsRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FeatureFlagsRepository(firestore);
  });

  test('reads every flag by key, with defaults for missing audiences',
      () async {
    await firestore.collection('feature_flags').doc('devotionals').set({
      'enabled': true,
      'rollout_percentage': 25,
      'user_ids': ['user-1', 'user-2'],
      'admins': true,
      'description': 'Community devotionals',
    });
    await firestore
        .collection('feature_flags')
        .doc('prayer_wall')
        .set({'enabled': false});

    final flags = await repository.watchFlags().first;

    expect(flags, {
      'devotionals': const FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 25,
        userIds: {'user-1', 'user-2'},
        admins: true,
      ),
      'prayer_wall': const FeatureFlag(key: 'prayer_wall'),
    });
  });

  test('accepts a whole-number double percentage', () async {
    await firestore
        .collection('feature_flags')
        .doc('devotionals')
        .set({'enabled': true, 'rollout_percentage': 50.0});

    final flags = await repository.watchFlags().first;

    expect(flags['devotionals']!.rolloutPercentage, 50);
  });

  test('skips malformed flags', () async {
    final flags = firestore.collection('feature_flags');
    await flags.doc('no_enabled').set({'rollout_percentage': 100});
    await flags.doc('enabled_string').set({'enabled': 'true'});
    await flags
        .doc('too_much')
        .set({'enabled': true, 'rollout_percentage': 101});
    await flags
        .doc('negative')
        .set({'enabled': true, 'rollout_percentage': -1});
    await flags.doc('ok').set({'enabled': true});

    expect((await repository.watchFlags().first).keys, ['ok']);
  });

  test('emits again when a flag changes', () async {
    final ref = firestore.collection('feature_flags').doc('devotionals');
    await ref.set({'enabled': false});

    final emitted = <Map<String, FeatureFlag>>[];
    final sub = repository.watchFlags().listen(emitted.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    await ref.update({'enabled': true, 'rollout_percentage': 100});
    await pumpEventQueue();
    await ref.delete();
    await pumpEventQueue();

    expect(emitted.map((f) => f['devotionals']?.enabled), [false, true, null]);
  });

  test('reads the blocklist and the minimum app version', () async {
    await firestore.collection('feature_flags').doc('devotionals').set({
      'enabled': true,
      'rollout_percentage': 100,
      'blocked_user_ids': ['user-3', 'user-3', 'user-4'],
      'min_app_version': ' 3.2.0 ',
    });

    final flags = await repository.watchFlags().first;

    expect(
      flags['devotionals'],
      const FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 100,
        blockedUserIds: {'user-3', 'user-4'},
        minAppVersion: '3.2.0',
      ),
    );
  });

  test('missing, null, empty or blank new fields have no effect', () async {
    final flags = firestore.collection('feature_flags');
    await flags.doc('missing').set({'enabled': true});
    await flags.doc('nulls').set(
        {'enabled': true, 'blocked_user_ids': null, 'min_app_version': null});
    await flags
        .doc('empty')
        .set({'enabled': true, 'blocked_user_ids': [], 'min_app_version': ''});
    await flags.doc('blank').set({'enabled': true, 'min_app_version': '   '});

    final read = await repository.watchFlags().first;

    for (final key in ['missing', 'nulls', 'empty', 'blank']) {
      expect(read[key], FeatureFlag(key: key, enabled: true), reason: key);
    }
  });

  test('skips flags whose new fields could widen the audience', () async {
    final flags = firestore.collection('feature_flags');
    for (final (id, version) in [
      ('word', 'latest'),
      ('trailing_dot', '3.'),
      ('prefixed', 'v3.2.0'),
      ('suffix_only', '-beta'),
    ]) {
      await flags.doc(id).set({'enabled': true, 'min_app_version': version});
    }
    await flags.doc('number').set({'enabled': true, 'min_app_version': 3});
    await flags
        .doc('blocked_string')
        .set({'enabled': true, 'blocked_user_ids': 'user-1'});
    await flags.doc('ok').set({'enabled': true, 'min_app_version': '3.2'});

    expect((await repository.watchFlags().first).keys, ['ok']);
  });

  test('a document in the original format evaluates exactly as before',
      () async {
    await firestore.collection('feature_flags').doc('devotionals').set({
      'enabled': true,
      'rollout_percentage': 43,
      'user_ids': ['user-9'],
      'admins': true,
      'description': 'Community devotionals',
      'updated_by': 'uid-admin',
    });

    final flag = (await repository.watchFlags().first)['devotionals'];

    expect(flag!.blockedUserIds, isEmpty);
    expect(flag.minAppVersion, isNull);
    bool check(LocalUser user, String appVersion) => isFeatureEnabled(
          feature: Feature.devotionals,
          flag: flag,
          user: user,
          appVersion: appVersion,
        );
    for (final version in ['3.0.1', '', 'not-a-version']) {
      expect(check(buildUser(id: 'user-1'), version), isTrue); // bucket 42
      expect(check(buildUser(id: 'u3'), version), isFalse); // bucket 91
      expect(check(buildUser(id: 'user-9'), version), isTrue); // listed
      expect(check(buildUser(id: 'u3', isAdmin: true), version), isTrue);
    }
  });
}
