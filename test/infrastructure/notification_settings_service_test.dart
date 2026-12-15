import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/application/notification_settings/notification_settings_cubit.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';
import 'package:wpa_app/domain/notification_settings/interfaces.dart';
import 'package:wpa_app/infrastructure/authentication/user_document.dart';
import 'package:wpa_app/infrastructure/notification_settings/notification_settings_service.dart';

import '_support/fakes.dart';

/// Firestore field of each setting: those written by the pre-refactor
/// service, one per setter, and the challenge group ones added since.
const settingFields = {
  NotificationSetting.dailyEngagementReminder: 'daily_engagement_reminder',
  NotificationSetting.prayers: 'prayers',
  NotificationSetting.newPrayerRequest: 'new_prayer_request',
  NotificationSetting.testimonies: 'testimonies',
  NotificationSetting.newTestimony: 'new_testimony',
  NotificationSetting.newForumThread: 'new_forum_thread',
  NotificationSetting.forumCommentReplies: 'forum_comment_replies',
  NotificationSetting.forumThreadComments: 'forum_thread_comments',
  NotificationSetting.forumCommentLikes: 'forum_comment_likes',
  NotificationSetting.challengeGroupNudges: 'challenge_group_nudges',
  NotificationSetting.challengeGroupUpdates: 'challenge_group_updates',
  NotificationSetting.challengeGroupReminders: 'challenge_group_reminders',
};

class _DeviceTimeZone implements IDeviceTimeZone {
  _DeviceTimeZone(this.zone);
  final String? zone;
  @override
  Future<String?> current() async => zone;
}

void main() {
  late FakeFirebaseFirestore firestore;
  late NotificationSettingsService service;

  DocumentReference<Map<String, dynamic>> settingsDoc() => firestore
      .collection('users')
      .doc(testUser.id)
      .collection('notification_settings')
      .doc('ns1');

  setUp(() {
    firestore = FakeFirebaseFirestore();
    service = NotificationSettingsService(
      firestore,
      sessionWith(),
    );
  });

  test('every setting maps to its Firestore field', () {
    expect(kNotificationSettingFields, settingFields);
    expect(kNotificationSettingFields.keys,
        unorderedEquals(NotificationSetting.values));
  });

  test('getNotificationSettings reads the registration document', () async {
    await settingsDoc().set({
      ...defaultNotificationSettings(),
      'prayers': false,
      'threads_followed': ['th1', 'th2'],
    });

    expect(
      await service.getNotificationSettings(),
      const NotificationSettingsEntity(
        id: 'ns1',
        dailyEngagementReminder: true,
        prayers: false,
        newPrayerRequest: true,
        testimonies: true,
        newTestimony: true,
        newForumThread: true,
        forumCommentReplies: true,
        forumThreadComments: true,
        forumCommentLikes: true,
        challengeGroupNudges: true,
        challengeGroupUpdates: true,
        challengeGroupReminders: true,
        threadsFollowed: ['th1', 'th2'],
      ),
    );
  });

  test('missing flags read as false and missing threads as empty', () async {
    await settingsDoc().set({'prayers': true});

    final settings = await service.getNotificationSettings();

    expect(settings.prayers, isTrue);
    expect(settings.dailyEngagementReminder, isFalse);
    expect(settings.forumCommentLikes, isFalse);
    // Documents from before the challenge group settings.
    expect(settings.challengeGroupNudges, isFalse);
    expect(settings.threadsFollowed, isEmpty);
  });

  group('daily reminder time', () {
    test('sign-up defaults to 10:00', () {
      expect(defaultNotificationSettings()[kDailyReminderTimeField], '10:00');
    });

    test('reads the stored time', () async {
      await settingsDoc().set({
        ...defaultNotificationSettings(),
        kDailyReminderTimeField: '19:30',
      });

      expect((await service.getNotificationSettings()).dailyReminderTime,
          const ReminderTime(19, 30));
    });

    test('a missing or invalid time reads as 10:00 (older documents)',
        () async {
      for (final value in [null, '7:00', '07:15', 730, '24:00']) {
        await settingsDoc().set({
          'daily_engagement_reminder': true,
          if (value != null) kDailyReminderTimeField: value,
        });
        expect((await service.getNotificationSettings()).dailyReminderTime,
            ReminderTime.defaultTime,
            reason: '$value');
      }
    });

    test('setDailyReminderTime saves the device time zone with the time',
        () async {
      await settingsDoc().set(defaultNotificationSettings());
      service = NotificationSettingsService(
          firestore, sessionWith(), _DeviceTimeZone('America/Halifax'));

      await service.setDailyReminderTime(const ReminderTime(8, 0));

      expect((await settingsDoc().get()).data(), {
        ...defaultNotificationSettings(),
        kDailyReminderTimeField: '08:00',
        kTimeZoneField: 'America/Halifax',
      });
      expect((await service.getNotificationSettings()).timeZone,
          'America/Halifax');
    });

    test('setDailyReminderTime saves only the time if the zone is unknown',
        () async {
      await settingsDoc().set(defaultNotificationSettings());
      service = NotificationSettingsService(
          firestore, sessionWith(), _DeviceTimeZone(null));

      await service.setDailyReminderTime(const ReminderTime(8, 0));

      expect((await settingsDoc().get()).data(), {
        ...defaultNotificationSettings(),
        kDailyReminderTimeField: '08:00',
      });
    });

    test('a document without a time zone reads as null', () async {
      await settingsDoc().set(defaultNotificationSettings());
      expect((await service.getNotificationSettings()).timeZone, isNull);
    });

    test('syncTimeZone saves a new zone', () async {
      await settingsDoc().set(defaultNotificationSettings());

      await service.syncTimeZone('America/Halifax');
      expect((await settingsDoc().get()).data()![kTimeZoneField],
          'America/Halifax');

      await service.syncTimeZone('America/Toronto');
      expect((await settingsDoc().get()).data()![kTimeZoneField],
          'America/Toronto');
    });

    test('syncTimeZone does not create a settings document', () async {
      await service.syncTimeZone('America/Halifax');

      final docs = await firestore
          .collection('users')
          .doc(testUser.id)
          .collection('notification_settings')
          .get();
      expect(docs.docs, isEmpty);
    });

    test('setDailyReminderTime writes only the time', () async {
      await settingsDoc().set(defaultNotificationSettings());

      await service.setDailyReminderTime(const ReminderTime(6, 30));

      expect((await settingsDoc().get()).data(), {
        ...defaultNotificationSettings(),
        kDailyReminderTimeField: '06:30',
      });
    });
  });

  group('without a settings document (made outside sign-up)', () {
    CollectionReference<Map<String, dynamic>> settings() => firestore
        .collection('users')
        .doc(testUser.id)
        .collection('notification_settings');

    test('getNotificationSettings creates the sign-up defaults', () async {
      final read = await service.getNotificationSettings();

      expect(read.id, kDefaultNotificationSettingsId);
      for (final setting in NotificationSetting.values) {
        expect(read.valueOf(setting), isTrue, reason: setting.name);
      }
      expect(read.threadsFollowed, isEmpty);
      final docs = (await settings().get()).docs;
      expect(docs.map((d) => d.id), [kDefaultNotificationSettingsId]);
      expect(docs.single.data(), defaultNotificationSettings());
    });

    test(
        'opening the settings page loads them instead of an error (an '
        'account made in the admin portal)', () async {
      final cubit = NotificationSettingsCubit(service);
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.errorMessage, isNull);
      expect(cubit.state.settings!.dailyEngagementReminder, isTrue);
      expect((await settings().get()).docs, hasLength(1));
    });

    test('setSetting creates them, then writes the setting', () async {
      await service.setSetting(NotificationSetting.prayers, false);

      final docs = (await settings().get()).docs;
      expect(docs.single.data(), {
        ...defaultNotificationSettings(),
        'prayers': false,
      });
    });

    test('followThread creates them, then follows', () async {
      await service.followThread('th1');

      expect((await settings().get()).docs.single.data(), {
        ...defaultNotificationSettings(),
        'threads_followed': ['th1'],
      });
    });

    test('later reads use the created document', () async {
      await service.getNotificationSettings();
      await service.setSetting(NotificationSetting.prayers, false);

      final read = await service.getNotificationSettings();
      expect(read.prayers, isFalse);
      expect((await settings().get()).docs, hasLength(1));
    });
  });

  for (final setting in NotificationSetting.values) {
    test(
        'setSetting(${setting.name}) writes only '
        '${settingFields[setting]}', () async {
      await settingsDoc().set(defaultNotificationSettings());

      await service.setSetting(setting, false);

      expect((await settingsDoc().get()).data(), {
        ...defaultNotificationSettings(),
        settingFields[setting]!: false,
      });

      await service.setSetting(setting, true);
      expect((await settingsDoc().get()).data(), defaultNotificationSettings());
    });
  }

  test('follow / unfollow thread update threads_followed', () async {
    await settingsDoc().set(defaultNotificationSettings());

    await service.followThread('th1');
    await service.followThread('th2');
    await service.followThread('th1');
    expect((await settingsDoc().get()).data(), {
      ...defaultNotificationSettings(),
      'threads_followed': ['th1', 'th2'],
    });

    await service.unfollowThread('th1');
    expect((await settingsDoc().get()).data(), {
      ...defaultNotificationSettings(),
      'threads_followed': ['th2'],
    });
  });
}
