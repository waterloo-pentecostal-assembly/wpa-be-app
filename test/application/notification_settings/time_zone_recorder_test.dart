import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/notification_settings/time_zone_recorder.dart';
import 'package:wpa_app/domain/common/error_reporting.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSession session;
  late FakeDeviceTimeZone device;
  late FakeNotificationSettingsService settings;

  setUp(() {
    session = FakeSession();
    device = FakeDeviceTimeZone('America/Toronto');
    settings = FakeNotificationSettingsService();
  });

  TimeZoneRecorder start() {
    final recorder = TimeZoneRecorder(device, settings, session);
    addTearDown(recorder.close);
    return recorder;
  }

  Future<void> settle() => pumpEventQueue();

  test('the app launching signed in saves the device zone', () async {
    session = FakeSession(buildUser(id: 'u1'));
    start();
    await settle();
    expect(settings.syncedTimeZones, ['America/Toronto']);
  });

  test('signing in saves it; profile updates do not', () async {
    start();
    await settle();
    expect(settings.syncedTimeZones, isEmpty, reason: 'signed out');

    session.user = buildUser(id: 'u1');
    await settle();
    session.user = buildUser(id: 'u1', profilePhoto: 'photo.png');
    await settle();
    expect(settings.syncedTimeZones, ['America/Toronto']);
  });

  test('coming back from the background only saves a changed zone', () async {
    session = FakeSession(buildUser(id: 'u1'));
    final recorder = start();
    await settle();

    recorder.appShown();
    await settle();
    expect(settings.syncedTimeZones, ['America/Toronto'],
        reason: 'same zone, already saved this session');

    // Landed in Halifax.
    device.zone = 'America/Halifax';
    recorder.appShown();
    await settle();
    expect(settings.syncedTimeZones, ['America/Toronto', 'America/Halifax']);
  });

  test('each new session checks again', () async {
    start();
    session.user = buildUser(id: 'u1');
    await settle();
    session.user = null;
    session.user = buildUser(id: 'u2');
    await settle();
    expect(settings.syncedTimeZones, ['America/Toronto', 'America/Toronto']);
  });

  test('an unknown zone saves nothing', () async {
    device.zone = null;
    session = FakeSession(buildUser(id: 'u1'));
    start();
    await settle();
    expect(settings.syncedTimeZones, isEmpty);
  });

  test('a failed save is reported, and retried next time', () async {
    final reported = <Object>[];
    ErrorHooks.install(record: (e, _) => reported.add(e));
    addTearDown(ErrorHooks.reset);
    settings.failOn('syncTimeZone', StateError('offline'));
    session = FakeSession(buildUser(id: 'u1'));
    final recorder = start();
    await settle();
    expect(reported, hasLength(1));

    settings.succeedOn('syncTimeZone');
    recorder.appShown();
    await settle();
    expect(settings.callCount('syncTimeZone'), 2);
  });

  test('stops listening once closed', () async {
    final recorder = start();
    await recorder.close();
    session.user = buildUser(id: 'u1');
    await settle();
    expect(settings.syncedTimeZones, isEmpty);
  });
}
