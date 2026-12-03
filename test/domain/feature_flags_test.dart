import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/feature_flags/entities.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';
import 'package:wpa_app/domain/feature_flags/overrides.dart';
import 'package:wpa_app/domain/feature_flags/policies.dart';

import '../helpers/fakes.dart';

void main() {
  group('rolloutBucket', () {
    test('matches the vectors shared with the admin portal', () {
      // Also in docs/specs/admin_feature_flags.md: change neither.
      expect(rolloutBucket('devotionals', 'Yf5knOfwuUW3db4S9v2y9iG1xUj1'), 41);
      expect(rolloutBucket('devotionals', 'user-1'), 42);
      expect(rolloutBucket('devotionals', 'user-2'), 23);
      expect(rolloutBucket('devotionals', 'u3'), 91);
      expect(rolloutBucket('prayer_wall', 'user-1'), 70);
      expect(rolloutBucket('devotionals', ''), 47);
      expect(rolloutBucket('dévotionals', 'ü-1'), 99);
    });

    test('spreads users evenly over 0 to 99', () {
      final buckets = [
        for (var i = 0; i < 10000; i++) rolloutBucket('devotionals', 'uid-$i'),
      ];
      expect(buckets.every((b) => b >= 0 && b < 100), isTrue);
      final underHalf = buckets.where((b) => b < 50).length;
      expect(underHalf, inInclusiveRange(4800, 5200));
    });
  });

  group('isFeatureEnabled', () {
    const feature = Feature.devotionals;
    final user = buildUser(id: 'user-1'); // bucket 42
    final admin = buildUser(id: 'user-2', isAdmin: true); // bucket 23

    bool check(
      FeatureFlag? flag, [
      LocalUser? who,
      String appVersion = '3.2.0',
      Map<Feature, bool> overrides = const {},
    ]) =>
        isFeatureEnabled(
          feature: feature,
          flag: flag,
          user: who ?? user,
          appVersion: appVersion,
          overrides: overrides,
        );

    test('without a flag, the feature has its default', () {
      expect(feature.defaultEnabled, isFalse);
      expect(check(null), isFalse);
    });

    test('a disabled flag is off for everyone', () {
      const flag = FeatureFlag(
        key: 'devotionals',
        rolloutPercentage: 100,
        userIds: {'user-1'},
        admins: true,
      );
      expect(check(flag), isFalse);
      expect(check(flag, admin), isFalse);
    });

    test('is off when signed out, even at 100 percent', () {
      const flag = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 100,
        admins: true,
      );
      expect(
        isFeatureEnabled(
          feature: feature,
          flag: flag,
          user: null,
          appVersion: '3.2.0',
        ),
        isFalse,
      );
    });

    test('an enabled flag with no audience is off', () {
      const flag = FeatureFlag(key: 'devotionals', enabled: true);
      expect(check(flag), isFalse);
      expect(check(flag, admin), isFalse);
    });

    test('100 percent is everyone', () {
      const flag = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 100,
      );
      expect(check(flag), isTrue);
      expect(check(flag, admin), isTrue);
    });

    test('a percentage includes users whose bucket is below it', () {
      FeatureFlag at(int percentage) => FeatureFlag(
            key: 'devotionals',
            enabled: true,
            rolloutPercentage: percentage,
          );
      expect(check(at(42)), isFalse);
      expect(check(at(43)), isTrue);
      expect(check(at(24), admin), isTrue);
      expect(check(at(23), admin), isFalse);
    });

    test('listed users get it whatever the percentage', () {
      const flag = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        userIds: {'user-1'},
      );
      expect(check(flag), isTrue);
      expect(check(flag, buildUser(id: 'someone-else')), isFalse);
    });

    test('admins get it when admins are included', () {
      const flag = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        admins: true,
      );
      expect(check(flag, admin), isTrue);
      expect(check(flag), isFalse);
    });

    group('order (first match wins)', () {
      // Every audience at once: without a blocking step, both users get it.
      const everyone = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 100,
        userIds: {'user-1', 'user-2'},
        admins: true,
      );

      FeatureFlag withChanges({
        bool enabled = true,
        Set<String> blocked = const {},
        String? minAppVersion,
      }) =>
          FeatureFlag(
            key: everyone.key,
            enabled: enabled,
            rolloutPercentage: everyone.rolloutPercentage,
            userIds: everyone.userIds,
            admins: everyone.admins,
            blockedUserIds: blocked,
            minAppVersion: minAppVersion,
          );

      test('the baseline gives it to the user and the admin', () {
        expect(check(everyone), isTrue);
        expect(check(everyone, admin), isTrue);
      });

      test('an override beats everything, in both directions', () {
        const on = {Feature.devotionals: true};
        const off = {Feature.devotionals: false};
        // Beats the default (no flag) and a disabled flag.
        expect(check(null, user, '3.2.0', on), isTrue);
        expect(check(withChanges(enabled: false), user, '3.2.0', on), isTrue);
        // Beats a minimum version and the blocklist.
        expect(
          check(withChanges(minAppVersion: '9.0.0'), user, '3.2.0', on),
          isTrue,
        );
        expect(
          check(withChanges(blocked: {'user-1'}), user, '3.2.0', on),
          isTrue,
        );
        // Beats every audience.
        expect(check(everyone, user, '3.2.0', off), isFalse);
        expect(check(everyone, admin, '3.2.0', off), isFalse);
      });

      test('an override applies even when signed out', () {
        expect(
          isFeatureEnabled(
            feature: feature,
            flag: null,
            user: null,
            appVersion: '3.2.0',
            overrides: const {Feature.devotionals: true},
          ),
          isTrue,
        );
      });

      test('without a flag, the default applies whatever the version', () {
        expect(check(null, admin, ''), feature.defaultEnabled);
      });

      test('the off switch beats the version, blocklist and audiences', () {
        final flag = withChanges(enabled: false);
        expect(check(flag), isFalse);
        expect(check(flag, admin), isFalse);
      });

      test('the minimum version beats listed users and admins', () {
        final flag = withChanges(minAppVersion: '3.3.0');
        expect(check(flag, user, '3.2.9'), isFalse);
        expect(check(flag, admin, '3.2.9'), isFalse);
        expect(check(flag, user, '3.3.0'), isTrue);
        expect(check(flag, admin, '3.3.0'), isTrue);
      });

      test('the blocklist beats listed users, admins and 100 percent', () {
        final flag = withChanges(blocked: {'user-1', 'user-2'});
        expect(check(flag), isFalse);
        expect(check(flag, admin), isFalse);
        expect(check(flag, buildUser(id: 'someone-else')), isTrue);
      });

      test('admins come before the list and the rollout', () {
        const flag =
            FeatureFlag(key: 'devotionals', enabled: true, admins: true);
        expect(check(flag, admin), isTrue);
      });

      test('listed users come before the rollout', () {
        const flag = FeatureFlag(
          key: 'devotionals',
          enabled: true,
          userIds: {'user-1'},
        );
        expect(check(flag), isTrue);
      });
    });

    test('a flag without the new fields evaluates as before', () {
      // No blocklist and no minimum: any app version, even an empty one.
      const flag = FeatureFlag(
        key: 'devotionals',
        enabled: true,
        rolloutPercentage: 43,
      );
      expect(check(flag, user, ''), isTrue);
      expect(check(flag, user, 'garbage'), isTrue);
      expect(check(flag, admin, ''), isTrue);
    });
  });

  group('parseVersion', () {
    test('reads dotted numbers', () {
      expect(parseVersion('3.1.0'), [3, 1, 0]);
      expect(parseVersion('3'), [3]);
      expect(parseVersion(' 3.10.2 '), [3, 10, 2]);
      expect(parseVersion('3.2.0+45'), [3, 2, 0]);
      expect(parseVersion('3.2.0-beta.1'), [3, 2, 0]);
      expect(parseVersion('3.2-rc+7'), [3, 2]);
    });

    test('rejects anything else', () {
      for (final bad in [
        '',
        '   ',
        '+45',
        '-beta',
        '3.',
        '.3',
        '3..1',
        'v3.1',
        '3.x',
        '3.1 .0',
        'three',
        '3,1',
        '99999999999999999999',
      ]) {
        expect(parseVersion(bad), isNull, reason: '"$bad"');
      }
    });
  });

  group('meetsMinimumVersion', () {
    bool meets(String app, String? minimum) =>
        meetsMinimumVersion(appVersion: app, minimumVersion: minimum);

    test('no minimum means any version, even an unparseable one', () {
      expect(meets('3.0.1', null), isTrue);
      expect(meets('', null), isTrue);
      expect(meets('nonsense', null), isTrue);
    });

    test('equal versions pass', () {
      expect(meets('3.2.0', '3.2.0'), isTrue);
    });

    test('missing parts count as 0', () {
      expect(meets('3.1', '3.1.0'), isTrue);
      expect(meets('3.1.0', '3.1'), isTrue);
      expect(meets('3.1', '3.1.1'), isFalse);
      expect(meets('3.1.0.1', '3.1'), isTrue);
    });

    test('parts compare as numbers', () {
      expect(meets('3.10.0', '3.9.9'), isTrue);
      expect(meets('3.9.9', '3.10.0'), isFalse);
      expect(meets('4.0.0', '3.99.99'), isTrue);
      expect(meets('2.99.99', '3.0.0'), isFalse);
    });

    test('build and pre-release suffixes are ignored', () {
      expect(meets('3.2.0+45', '3.2.0'), isTrue);
      expect(meets('3.2.0-beta', '3.2.0'), isTrue);
      expect(meets('3.1.9+999', '3.2.0'), isFalse);
      expect(meets('3.2.0', '3.2.0-beta'), isTrue);
    });

    test('fails closed on an empty or unparseable app version', () {
      expect(meets('', '3.0.0'), isFalse);
      expect(meets('  ', '0'), isFalse);
      expect(meets('dev', '3.0.0'), isFalse);
      expect(meets('3.x', '3.0.0'), isFalse);
    });
  });

  group('parseFeatureOverrides', () {
    test('accepts every value spelling', () {
      for (final on in ['on', 'true', '1']) {
        expect(parseFeatureOverrides('devotionals=$on'),
            {Feature.devotionals: true},
            reason: on);
      }
      for (final off in ['off', 'false', '0']) {
        expect(parseFeatureOverrides('devotionals=$off'),
            {Feature.devotionals: false},
            reason: off);
      }
    });

    test('is case-insensitive and trims', () {
      expect(parseFeatureOverrides(' Devotionals = ON '),
          {Feature.devotionals: true});
      expect(parseFeatureOverrides('DEVOTIONALS=False'),
          {Feature.devotionals: false});
    });

    test('ignores unknown keys and malformed entries', () {
      expect(parseFeatureOverrides(''), isEmpty);
      expect(parseFeatureOverrides('prayer_wall=on'), isEmpty);
      expect(parseFeatureOverrides('devotionals'), isEmpty);
      expect(parseFeatureOverrides('devotionals=yes'), isEmpty);
      expect(parseFeatureOverrides('devotionals=on=off'), isEmpty);
      expect(parseFeatureOverrides('=on'), isEmpty);
      // A typo affects only its own entry.
      expect(
        parseFeatureOverrides('devotinals=off,,devotionals=on,other=maybe'),
        {Feature.devotionals: true},
      );
    });

    test('the last entry for a feature wins', () {
      expect(parseFeatureOverrides('devotionals=on,devotionals=off'),
          {Feature.devotionals: false});
    });
  });
}
