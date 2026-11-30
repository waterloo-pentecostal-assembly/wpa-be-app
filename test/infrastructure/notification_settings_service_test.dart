import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/application/notification_settings/notification_settings_cubit.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';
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
