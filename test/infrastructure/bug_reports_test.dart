import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wpa_app/domain/authentication/exceptions.dart';
import 'package:wpa_app/domain/bug_reports/entities.dart';
import 'package:wpa_app/infrastructure/bug_reports/bug_report_repository.dart';
import 'package:wpa_app/infrastructure/bug_reports/diagnostics_collector.dart';
import 'package:wpa_app/infrastructure/bug_reports/diagnostics_log.dart';
import 'package:wpa_app/infrastructure/session/app_session.dart';

import '../helpers/fakes.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockUserInfo extends Mock implements UserInfo {}

class _MockMessaging extends Mock implements FirebaseMessaging {}

const _report = BugReport(
  category: BugReportCategory.looksWrong,
  description: 'The buttons overlap',
);

IosDeviceInfo _iPhone() => IosDeviceInfo.fromMap({
      'name': 'iPhone',
      'systemName': 'iOS',
      'systemVersion': '18.1',
      'model': 'iPhone',
      'modelName': 'iPhone 16 Pro',
      'localizedModel': 'iPhone',
      'identifierForVendor': 'VENDOR-ID',
      'freeDiskSize': 20 * 1024 * 1024 * 1024,
      'totalDiskSize': 128 * 1024 * 1024 * 1024,
      'isPhysicalDevice': true,
      'physicalRamSize': 8192,
      'availableRamSize': 2048,
      'isiOSAppOnMac': false,
      'isiOSAppOnVision': false,
      'utsname': {
        'sysname': 'Darwin',
        'nodename': 'Adas-iPhone',
        'release': '24.1.0',
        'version': 'Darwin Kernel',
        'machine': 'iPhone17,1',
      },
    });

AndroidDeviceInfo _pixel() => AndroidDeviceInfo.fromMap({
      'version': {
        'codename': 'REL',
        'incremental': '1',
        'previewSdkInt': 0,
        'release': '15',
        'sdkInt': 35,
        'securityPatch': '2026-10-05',
      },
      'board': 'shiba',
      'bootloader': 'b1',
      'brand': 'google',
      'device': 'shiba',
      'display': 'AP4A.261005.001',
      'fingerprint': 'google/shiba/shiba:15',
      'hardware': 'shiba',
      'host': 'build',
      'id': 'AP4A',
      'manufacturer': 'Google',
      'model': 'Pixel 8',
      'product': 'shiba',
      'name': 'Pixel 8',
      'supported32BitAbis': <String>[],
      'supported64BitAbis': ['arm64-v8a'],
      'supportedAbis': ['arm64-v8a'],
      'tags': 'release-keys',
      'time': 0,
      'type': 'user',
      'isPhysicalDevice': true,
      'freeDiskSize': 10 * 1024 * 1024 * 1024,
      'totalDiskSize': 256 * 1024 * 1024 * 1024,
      'systemFeatures': <String>[],
      'isLowRamDevice': false,
      'physicalRamSize': 8000,
      'availableRamSize': 3000,
    });

const _notificationSettings = NotificationSettings(
  alert: AppleNotificationSetting.enabled,
  announcement: AppleNotificationSetting.disabled,
  authorizationStatus: AuthorizationStatus.authorized,
  badge: AppleNotificationSetting.enabled,
  carPlay: AppleNotificationSetting.disabled,
  lockScreen: AppleNotificationSetting.enabled,
  notificationCenter: AppleNotificationSetting.enabled,
  showPreviews: AppleShowPreviewSetting.always,
  timeSensitive: AppleNotificationSetting.disabled,
  criticalAlert: AppleNotificationSetting.disabled,
  sound: AppleNotificationSetting.disabled,
  providesAppNotificationSettings: AppleNotificationSetting.disabled,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DiagnosticsLog', () {
    test('keeps the latest screens, not counting repeats', () {
      var now = DateTime(2026, 11, 30, 9);
      final log = DiagnosticsLog(clock: () => now, maxScreens: 3);
      expect(log.startedAt, DateTime(2026, 11, 30, 9));

      for (final location in ['/engage', '/engage', '', '/community']) {
        now = now.add(const Duration(minutes: 1));
        log.recordScreen(location);
      }
      expect(
          [for (final s in log.screens) s.location], ['/engage', '/community']);
      expect(log.screens.first.at, DateTime(2026, 11, 30, 9, 1));

      log
        ..recordScreen('/profile')
        ..recordScreen('/profile/report-problem');
      expect([for (final s in log.screens) s.location],
          ['/community', '/profile', '/profile/report-problem']);
    });

    test('keeps the latest errors with the top of their stack', () {
      final log = DiagnosticsLog(maxErrors: 2);
      final stack = StackTrace.fromString(
        [for (var i = 0; i < 30; i++) '#$i frame$i'].join('\n'),
      );
      log
        ..recordError(StateError('first'), null)
        ..recordError(StateError('second'), stack)
        ..recordError(ArgumentError('x' * 900), null);

      expect(log.errors, hasLength(2));
      final second = log.errors.first;
      expect(second.type, 'StateError');
      expect(second.message, 'Bad state: second');
      expect(
          second.stack.split('\n'), hasLength(DiagnosticsLog.maxStackFrames));
      expect(second.stack, startsWith('#0 frame0'));
      final last = log.errors.last;
      expect(last.stack, '');
      expect(last.message.length, DiagnosticsLog.maxMessageLength);
      expect(last.message, endsWith('…'));
    });
  });

  group('BugReportRepository', () {
    late FakeFirebaseFirestore firestore;
    late AppSession session;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      session = AppSession()..update(buildUser(id: 'u1'));
    });

    test('writes the report, its sender and every diagnostics section',
        () async {
      final at = DateTime.utc(2026, 11, 30, 9);
      await BugReportRepository(firestore, session).submit(
        _report,
        Diagnostics(
          summary: 'Version 3.0.1 · iPhone 16 Pro · iOS 18.1',
          sections: {
            'app': {'version': '3.0.1'},
            'session': {
              'recent_screens': [
                {'location': '/engage', 'at': at},
              ],
            },
          },
        ),
      );

      final docs = (await firestore.collection('bug_reports').get()).docs;
      expect(docs, hasLength(1));
      final data = docs.single.data();
      final user = session.currentUser!;
      expect(data['user_id'], 'u1');
      expect(data['user_snippet'], {
        'first_name': user.firstName,
        'last_name': user.lastName,
        'thumbnail': user.thumbnail,
      });
      expect(data.keys, isNot(contains('user_name')));
      expect(data.keys, isNot(contains('user_email')));
      expect(data['category'], 'looks_wrong');
      expect(data['description'], 'The buttons overlap');
      expect(data['summary'], 'Version 3.0.1 · iPhone 16 Pro · iOS 18.1');
      expect(data['status'], 'new');
      expect(data['created_at'], isA<Timestamp>());
      expect(data['app'], {'version': '3.0.1'});
      expect(data['session'], {
        'recent_screens': [
          {'location': '/engage', 'at': Timestamp.fromDate(at)},
        ],
      });
    });

    test('a section cannot replace the report fields', () {
      final doc = bugReportDocument(
        _report,
        const Diagnostics(sections: {
          'description': {'x': 1},
        }),
        buildUser(id: 'u1'),
      );
      expect(doc['description'], 'The buttons overlap');
    });

    test('every category has a stored value', () {
      expect(kBugReportCategoryValues.keys, BugReportCategory.values);
    });

    test('needs a signed-in user', () async {
      session.clear();
      await expectLater(
        BugReportRepository(firestore, session)
            .submit(_report, Diagnostics.empty),
        throwsA(isA<AuthenticationException>()),
      );
      expect((await firestore.collection('bug_reports').get()).docs, isEmpty);
    });
  });

  group('DiagnosticsCollector', () {
    final binding = TestWidgetsFlutterBinding.instance;
    final dispatcher = binding.platformDispatcher;
    final now = DateTime(2026, 11, 30, 9, 30);
    late _MockAuth auth;
    late _MockUser firebaseUser;
    late _MockMessaging messaging;
    late AppSession session;
    late DiagnosticsLog log;

    DiagnosticsCollector collector({
      DeviceInfoPlugin? deviceInfo,
      Future<PackageInfo> Function()? packageInfo,
    }) =>
        DiagnosticsCollector(
          log: log,
          session: session,
          auth: auth,
          messaging: messaging,
          appVersion: '3.0.1',
          environment: 'prod',
          firebaseProject: 'wpa-prod',
          deviceInfo: deviceInfo ??
              DeviceInfoPlugin.setMockInitialValues(
                iosDeviceInfo: _iPhone(),
                androidDeviceInfo: _pixel(),
              ),
          packageInfo: packageInfo ??
              () async => PackageInfo(
                    appName: 'WPA',
                    packageName: 'org.wpa.app',
                    version: '3.0.1',
                    buildNumber: '12',
                    installerStore: 'com.apple.testflight',
                  ),
          platformDispatcher: dispatcher,
          clock: () => now,
          timeout: const Duration(milliseconds: 50),
        );

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      auth = _MockAuth();
      firebaseUser = _MockUser();
      final provider = _MockUserInfo();
      when(() => provider.providerId).thenReturn('password');
      when(() => auth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.uid).thenReturn('u1');
      when(() => firebaseUser.email).thenReturn('ada@example.com');
      when(() => firebaseUser.emailVerified).thenReturn(true);
      when(() => firebaseUser.metadata).thenReturn(UserMetadata(
        DateTime.utc(2025, 1, 2).millisecondsSinceEpoch,
        DateTime.utc(2026, 11, 29).millisecondsSinceEpoch,
      ));
      when(() => firebaseUser.providerData).thenReturn([provider]);
      messaging = _MockMessaging();
      when(messaging.getNotificationSettings)
          .thenAnswer((_) async => _notificationSettings);
      when(messaging.getToken).thenAnswer((_) async => 'push-token');
      session = AppSession()..update(buildUser(id: 'u1', isAdmin: true));
      log = DiagnosticsLog(clock: () => DateTime(2026, 11, 30, 9))
        ..recordScreen('/engage')
        ..recordScreen('/profile')
        ..recordError(StateError('boom'), null);

      final view = dispatcher.implicitView!;
      view
        ..physicalSize = const Size(1206, 2622)
        ..devicePixelRatio = 3;
      dispatcher
        ..textScaleFactorTestValue = 1.25
        ..platformBrightnessTestValue = Brightness.dark
        ..accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(boldText: true)
        ..localeTestValue = const Locale('en', 'GB')
        ..localesTestValue = const [Locale('en', 'GB'), Locale('fr')]
        ..alwaysUse24HourFormatTestValue = true;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      dispatcher.implicitView!.reset();
      dispatcher.clearAllTestValues();
    });

    test('collects every section, with a summary', () async {
      final diagnostics = await collector().collect();
      final s = diagnostics.sections;

      expect(
          diagnostics.summary, 'Version 3.0.1 (12) · iPhone 16 Pro · iOS 18.1');
      expect(s.keys, [
        'app',
        'device',
        'display',
        'accessibility',
        'locale',
        'notifications',
        'account',
        'session',
      ]);
      expect(s['app'], containsPair('version', '3.0.1'));
      expect(s['app'], containsPair('build_number', '12'));
      expect(s['app'], containsPair('environment', 'prod'));
      expect(s['app'], containsPair('build_mode', 'debug'));
      expect(s['app'], containsPair('firebase_project', 'wpa-prod'));
      expect(s['app'], containsPair('installer_store', 'com.apple.testflight'));

      expect(s['device'], containsPair('platform', 'ios'));
      expect(s['device'], containsPair('model', 'iPhone 16 Pro'));
      expect(s['device'], containsPair('model_id', 'iPhone17,1'));
      expect(s['device'], containsPair('os_version', '18.1'));
      expect(s['device'], containsPair('ram_mb', 8192));
      expect(s['device'], containsPair('disk_free_mb', 20 * 1024));
      expect(s['device']!['processors'], isA<int>());
      // Not the device's name or identifier.
      expect(s['device']!.values, isNot(contains('VENDOR-ID')));
      expect(s['device']!.values, isNot(contains('Adas-iPhone')));

      expect(s['display'], {
        'brightness': 'dark',
        'width': 402,
        'height': 874,
        'pixel_ratio': 3.0,
        'orientation': 'portrait',
        'refresh_rate': isA<int>(),
      });
      expect(s['accessibility'], containsPair('text_scale', 1.25));
      expect(s['accessibility'], containsPair('bold_text', true));
      expect(s['accessibility'], containsPair('screen_reader', false));

      expect(s['locale'], containsPair('locale', 'en-GB'));
      expect(s['locale'], containsPair('locales', ['en-GB', 'fr']));
      expect(s['locale'], containsPair('uses_24_hour_clock', true));
      expect(
        s['locale']!['device_time'],
        startsWith('2026-11-30T09:30:00.000'),
      );

      expect(s['notifications'], {
        'permission': 'authorized',
        'alert': 'enabled',
        'badge': 'enabled',
        'sound': 'disabled',
        'lock_screen': 'enabled',
        'notification_center': 'enabled',
        'push_token': 'push-token',
      });

      expect(s['account'], containsPair('user_id', 'u1'));
      expect(s['account'], containsPair('is_admin', true));
      expect(s['account'], containsPair('email_verified', true));
      expect(s['account'], containsPair('sign_in_providers', ['password']));
      // The name and email are not copied (see user_snippet / users/{uid}).
      expect(s['account'], isNot(contains('name')));
      expect(s['account'], isNot(contains('email')));
      expect(
        s['account'],
        containsPair('account_created', DateTime.utc(2025, 1, 2)),
      );

      expect(s['session'], containsPair('minutes_since_start', 30));
      expect(s['session']!['recent_screens'], [
        {'location': '/profile', 'at': DateTime(2026, 11, 30, 9)},
        {'location': '/engage', 'at': DateTime(2026, 11, 30, 9)},
      ]);
      final errors = s['session']!['recent_errors']! as List;
      expect(errors.single, containsPair('message', 'Bad state: boom'));
    });

    test('on Android: make and model, and no iOS-only permission options',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final diagnostics = await collector().collect();
      expect(diagnostics.summary,
          'Version 3.0.1 (12) · Google Pixel 8 · Android 15');
      final device = diagnostics.sections['device']!;
      expect(device, containsPair('manufacturer', 'Google'));
      expect(device, containsPair('sdk', 35));
      expect(device, containsPair('security_patch', '2026-10-05'));
      expect(device, containsPair('abis', ['arm64-v8a']));
      expect(diagnostics.sections['notifications'], {
        'permission': 'authorized',
        'push_token': 'push-token',
      });
    });

    test('a detail that cannot be read is noted, not fatal', () async {
      when(messaging.getToken).thenAnswer((_) => Completer<String?>().future);
      when(messaging.getNotificationSettings)
          .thenThrow(StateError('no permission API'));

      final diagnostics = await collector(
        deviceInfo: DeviceInfoPlugin(), // no platform plugin in tests
        packageInfo: () async => throw StateError('no package info'),
      ).collect();

      final s = diagnostics.sections;
      expect(s['app'], containsPair('version', '3.0.1'));
      expect(
          s['app'], containsPair('package_info_error', contains('no package')));
      expect(s['app'], isNot(contains('build_number')));
      expect(s['device'], contains('device_info_error'));
      expect(s['notifications'], containsPair('push_token', null));
      expect(s['notifications'], contains('push_token_error'));
      expect(s['notifications'], contains('permission_error'));
      expect(diagnostics.summary, 'Version 3.0.1');
    });

    test('signed out: no account details', () async {
      session.clear();
      when(() => auth.currentUser).thenReturn(null);
      final account = (await collector().collect()).sections['account']!;
      expect(account['user_id'], isNull);
      expect(account['sign_in_providers'], isEmpty);
    });
  });

  test('formatUtcOffset', () {
    expect(formatUtcOffset(const Duration(hours: 5, minutes: 30)), '+05:30');
    expect(formatUtcOffset(const Duration(hours: -4)), '-04:00');
    expect(formatUtcOffset(Duration.zero), '+00:00');
  });
}
