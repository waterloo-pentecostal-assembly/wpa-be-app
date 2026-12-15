import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/authentication/session.dart';
import '../../domain/notification_settings/entities.dart';
import '../../domain/notification_settings/interfaces.dart';
import '../authentication/user_document.dart';
import '../common/firestore_data.dart';

/// Firestore field name for each [NotificationSetting].
const Map<NotificationSetting, String> kNotificationSettingFields = {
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

/// Firestore field of [NotificationSettingsEntity.dailyReminderTime]
/// (`"HH:mm"`; missing or invalid means [ReminderTime.defaultTime]).
const kDailyReminderTimeField = 'daily_engagement_reminder_time';

/// Firestore field of [NotificationSettingsEntity.timeZone] (IANA name).
const kTimeZoneField = 'time_zone';

/// Id of the settings document created for a user who has none (sign-up
/// gives its document a generated id).
const kDefaultNotificationSettingsId = 'default';

/// Stateless: the settings document id is looked up for each write.
class NotificationSettingsService implements INotificationSettingsService {
  NotificationSettingsService(
    this._firestore,
    this._session, [
    this._deviceTimeZone,
  ]);

  final FirebaseFirestore _firestore;
  final ISession _session;

  /// Saved with the reminder time; without it only the time is written.
  final IDeviceTimeZone? _deviceTimeZone;

  CollectionReference<Map<String, dynamic>> _settings() => _firestore
      .collection('users')
      .doc(_session.requireUser().id)
      .collection('notification_settings');

  /// The user's settings document. Sign-up writes it; when there is none
  /// (an account made outside the app's sign-up, or one whose sign-up
  /// stopped after the user document), it is created now with the same
  /// defaults.
  Future<DocumentSnapshot<Map<String, dynamic>>> _settingsDoc() async {
    final settings = _settings();
    final snapshot = await settings.get();
    if (snapshot.docs.isNotEmpty) return snapshot.docs.first;
    // A fixed id and a transaction: two screens doing this at once create
    // one document, and neither overwrites a change made in between.
    final created = settings.doc(kDefaultNotificationSettingsId);
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(created);
      if (!current.exists) {
        transaction.set(created, defaultNotificationSettings());
      }
    });
    return created.get();
  }

  /// A plain update (no transaction needed: nothing is read first), so it
  /// also queues while offline.
  Future<void> _update(Map<String, dynamic> data) async {
    final doc = await _settingsDoc();
    await doc.reference.update(data);
  }

  @override
  Future<NotificationSettingsEntity> getNotificationSettings() async {
    final doc = await _settingsDoc();
    final data = dataOf(doc);
    bool flag(NotificationSetting s) =>
        data.optional(kNotificationSettingFields[s]!, false);
    return NotificationSettingsEntity(
      id: doc.id,
      dailyEngagementReminder:
          flag(NotificationSetting.dailyEngagementReminder),
      prayers: flag(NotificationSetting.prayers),
      newPrayerRequest: flag(NotificationSetting.newPrayerRequest),
      testimonies: flag(NotificationSetting.testimonies),
      newTestimony: flag(NotificationSetting.newTestimony),
      newForumThread: flag(NotificationSetting.newForumThread),
      forumCommentReplies: flag(NotificationSetting.forumCommentReplies),
      forumThreadComments: flag(NotificationSetting.forumThreadComments),
      forumCommentLikes: flag(NotificationSetting.forumCommentLikes),
      challengeGroupNudges: flag(NotificationSetting.challengeGroupNudges),
      challengeGroupUpdates: flag(NotificationSetting.challengeGroupUpdates),
      challengeGroupReminders:
          flag(NotificationSetting.challengeGroupReminders),
      threadsFollowed: data.stringList('threads_followed'),
      dailyReminderTime: ReminderTime.tryParse(data[kDailyReminderTimeField]) ??
          ReminderTime.defaultTime,
      timeZone: data.nullable<String>(kTimeZoneField),
    );
  }

  // FCM topic (un)subscription is done by Cloud Functions reacting to these
  // flags (the Dart SDK cannot manage topics across a user's devices).
  @override
  Future<void> setSetting(NotificationSetting setting, bool enabled) async =>
      _update({kNotificationSettingFields[setting]!: enabled});

  @override
  Future<void> setDailyReminderTime(ReminderTime time) async {
    final timeZone = await _deviceTimeZone?.current();
    await _update({
      kDailyReminderTimeField: time.storageValue,
      if (timeZone != null) kTimeZoneField: timeZone,
    });
  }

  /// Reads the document first so an unchanged zone costs no write. Doesn't
  /// create a missing document: that happens when settings are opened.
  @override
  Future<void> syncTimeZone(String timeZone) async {
    final snapshot = await _settings().limit(1).get();
    if (snapshot.docs.isEmpty) return;
    final doc = snapshot.docs.first;
    if (doc.data()[kTimeZoneField] == timeZone) return;
    await doc.reference.update({kTimeZoneField: timeZone});
  }

  @override
  Future<void> followThread(String threadId) async => _update({
        'threads_followed': FieldValue.arrayUnion([threadId]),
      });

  @override
  Future<void> unfollowThread(String threadId) async => _update({
        'threads_followed': FieldValue.arrayRemove([threadId]),
      });
}
