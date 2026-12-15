import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';

void main() {
  group('ReminderTime', () {
    test('parses half-hour 24-hour times', () {
      expect(ReminderTime.tryParse('00:00'), const ReminderTime(0, 0));
      expect(ReminderTime.tryParse('07:30'), const ReminderTime(7, 30));
      expect(ReminderTime.tryParse('23:30'), const ReminderTime(23, 30));
    });

    test('rejects anything the backend would not send at', () {
      for (final value in [
        null,
        '',
        '7:00',
        '07:15',
        '24:00',
        '07:00:00',
        '10:00 AM',
        700
      ]) {
        expect(ReminderTime.tryParse(value), isNull, reason: '$value');
      }
    });

    test('stores as HH:mm', () {
      expect(const ReminderTime(6, 30).storageValue, '06:30');
      expect(ReminderTime.defaultTime.storageValue, '10:00');
    });

    test('all lists the 48 half hours in order, and index finds them', () {
      expect(ReminderTime.all, hasLength(48));
      expect(ReminderTime.all.first, const ReminderTime(0, 0));
      expect(ReminderTime.all.last, const ReminderTime(23, 30));
      for (var i = 0; i < ReminderTime.all.length; i++) {
        expect(ReminderTime.all[i].index, i);
        if (i > 0) {
          expect(ReminderTime.all[i - 1].compareTo(ReminderTime.all[i]),
              lessThan(0));
        }
      }
    });
  });

  test('settings default to the 10:00 reminder', () {
    const settings = NotificationSettingsEntity(
      id: 'x',
      dailyEngagementReminder: true,
      prayers: true,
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
      threadsFollowed: [],
    );
    expect(settings.dailyReminderTime, ReminderTime.defaultTime);
    expect(
      settings.copyWith(dailyReminderTime: const ReminderTime(7, 0)),
      isNot(settings),
    );
  });
}
