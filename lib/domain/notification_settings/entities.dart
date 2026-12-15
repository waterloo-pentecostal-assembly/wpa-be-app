import 'package:equatable/equatable.dart';

/// Individually toggleable notification preferences.
enum NotificationSetting {
  dailyEngagementReminder,
  prayers,
  newPrayerRequest,
  testimonies,
  newTestimony,
  newForumThread,
  forumCommentReplies,
  forumThreadComments,
  forumCommentLikes,
  challengeGroupNudges,
  challengeGroupUpdates,
  challengeGroupReminders,
}

/// Time of day of the daily engagement reminder, on the hour or half hour,
/// in the user's time zone ([NotificationSettingsEntity.timeZone]). Stored
/// as `"HH:mm"`, 24-hour.
class ReminderTime extends Equatable implements Comparable<ReminderTime> {
  const ReminderTime(this.hour, this.minute)
      : assert(hour >= 0 && hour < 24),
        assert(minute == 0 || minute == 30);

  /// What users get when they haven't picked a time (the old fixed 10 a.m.).
  static const defaultTime = ReminderTime(10, 0);

  /// Minutes between choosable times.
  static const slotMinutes = 30;

  final int hour;
  final int minute;

  static final _pattern = RegExp(r'^([01]\d|2[0-3]):(00|30)$');

  /// The time in [value] (`"07:30"`), or null if it isn't a valid slot.
  static ReminderTime? tryParse(Object? value) {
    if (value is! String) return null;
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    return ReminderTime(int.parse(match[1]!), int.parse(match[2]!));
  }

  /// Every choosable time, midnight to 11:30 p.m.
  static final List<ReminderTime> all = List.unmodifiable([
    for (var hour = 0; hour < 24; hour++)
      for (var minute = 0; minute < 60; minute += slotMinutes)
        ReminderTime(hour, minute),
  ]);

  /// Position of this time in [all].
  int get index => (hour * 60 + minute) ~/ slotMinutes;

  /// `"HH:mm"`, as stored in Firestore.
  String get storageValue =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  int compareTo(ReminderTime other) =>
      (hour * 60 + minute) - (other.hour * 60 + other.minute);

  @override
  List<Object?> get props => [hour, minute];

  @override
  String toString() => storageValue;
}

class NotificationSettingsEntity extends Equatable {
  const NotificationSettingsEntity({
    required this.id,
    required this.dailyEngagementReminder,
    required this.prayers,
    required this.newPrayerRequest,
    required this.testimonies,
    required this.newTestimony,
    required this.newForumThread,
    required this.forumCommentReplies,
    required this.forumThreadComments,
    required this.forumCommentLikes,
    required this.challengeGroupNudges,
    required this.challengeGroupUpdates,
    required this.challengeGroupReminders,
    required this.threadsFollowed,
    this.dailyReminderTime = ReminderTime.defaultTime,
    this.timeZone,
  });

  final String id;
  final bool dailyEngagementReminder;
  final bool prayers;
  final bool newPrayerRequest;
  final bool testimonies;
  final bool newTestimony;
  final bool newForumThread;
  final bool forumCommentReplies;
  final bool forumThreadComments;
  final bool forumCommentLikes;
  final bool challengeGroupNudges;
  final bool challengeGroupUpdates;
  final bool challengeGroupReminders;
  final List<String> threadsFollowed;

  /// When the daily engagement reminder is sent. The backend skips it on
  /// days the user has already done that day's engagement.
  final ReminderTime dailyReminderTime;

  /// IANA time zone of [dailyReminderTime] (the device's, kept up to date by
  /// the app). Null until the app has saved one; the backend then uses
  /// America/Toronto.
  final String? timeZone;

  bool valueOf(NotificationSetting setting) => switch (setting) {
        NotificationSetting.dailyEngagementReminder => dailyEngagementReminder,
        NotificationSetting.prayers => prayers,
        NotificationSetting.newPrayerRequest => newPrayerRequest,
        NotificationSetting.testimonies => testimonies,
        NotificationSetting.newTestimony => newTestimony,
        NotificationSetting.newForumThread => newForumThread,
        NotificationSetting.forumCommentReplies => forumCommentReplies,
        NotificationSetting.forumThreadComments => forumThreadComments,
        NotificationSetting.forumCommentLikes => forumCommentLikes,
        NotificationSetting.challengeGroupNudges => challengeGroupNudges,
        NotificationSetting.challengeGroupUpdates => challengeGroupUpdates,
        NotificationSetting.challengeGroupReminders => challengeGroupReminders,
      };

  NotificationSettingsEntity withSetting(NotificationSetting s, bool v) =>
      copyWith(
        dailyEngagementReminder:
            s == NotificationSetting.dailyEngagementReminder ? v : null,
        prayers: s == NotificationSetting.prayers ? v : null,
        newPrayerRequest: s == NotificationSetting.newPrayerRequest ? v : null,
        testimonies: s == NotificationSetting.testimonies ? v : null,
        newTestimony: s == NotificationSetting.newTestimony ? v : null,
        newForumThread: s == NotificationSetting.newForumThread ? v : null,
        forumCommentReplies:
            s == NotificationSetting.forumCommentReplies ? v : null,
        forumThreadComments:
            s == NotificationSetting.forumThreadComments ? v : null,
        forumCommentLikes:
            s == NotificationSetting.forumCommentLikes ? v : null,
        challengeGroupNudges:
            s == NotificationSetting.challengeGroupNudges ? v : null,
        challengeGroupUpdates:
            s == NotificationSetting.challengeGroupUpdates ? v : null,
        challengeGroupReminders:
            s == NotificationSetting.challengeGroupReminders ? v : null,
      );

  NotificationSettingsEntity copyWith({
    bool? dailyEngagementReminder,
    bool? prayers,
    bool? newPrayerRequest,
    bool? testimonies,
    bool? newTestimony,
    bool? newForumThread,
    bool? forumCommentReplies,
    bool? forumThreadComments,
    bool? forumCommentLikes,
    bool? challengeGroupNudges,
    bool? challengeGroupUpdates,
    bool? challengeGroupReminders,
    List<String>? threadsFollowed,
    ReminderTime? dailyReminderTime,
    String? timeZone,
  }) {
    return NotificationSettingsEntity(
      id: id,
      dailyEngagementReminder:
          dailyEngagementReminder ?? this.dailyEngagementReminder,
      prayers: prayers ?? this.prayers,
      newPrayerRequest: newPrayerRequest ?? this.newPrayerRequest,
      testimonies: testimonies ?? this.testimonies,
      newTestimony: newTestimony ?? this.newTestimony,
      newForumThread: newForumThread ?? this.newForumThread,
      forumCommentReplies: forumCommentReplies ?? this.forumCommentReplies,
      forumThreadComments: forumThreadComments ?? this.forumThreadComments,
      forumCommentLikes: forumCommentLikes ?? this.forumCommentLikes,
      challengeGroupNudges: challengeGroupNudges ?? this.challengeGroupNudges,
      challengeGroupUpdates:
          challengeGroupUpdates ?? this.challengeGroupUpdates,
      challengeGroupReminders:
          challengeGroupReminders ?? this.challengeGroupReminders,
      threadsFollowed: threadsFollowed ?? this.threadsFollowed,
      dailyReminderTime: dailyReminderTime ?? this.dailyReminderTime,
      timeZone: timeZone ?? this.timeZone,
    );
  }

  @override
  List<Object?> get props => [
        id,
        dailyEngagementReminder,
        prayers,
        newPrayerRequest,
        testimonies,
        newTestimony,
        newForumThread,
        forumCommentReplies,
        forumThreadComments,
        forumCommentLikes,
        challengeGroupNudges,
        challengeGroupUpdates,
        challengeGroupReminders,
        threadsFollowed,
        dailyReminderTime,
        timeZone,
      ];
}
