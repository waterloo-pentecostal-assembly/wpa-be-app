import 'entities.dart';

/// Notification preferences of the current user, stored in
/// `users/{uid}/notification_settings/{id}`. FCM topic (un)subscription is
/// performed by Cloud Functions reacting to these flags.
abstract class INotificationSettingsService {
  Future<NotificationSettingsEntity> getNotificationSettings();

  /// Sets one preference flag.
  Future<void> setSetting(NotificationSetting setting, bool enabled);

  /// Sets when the daily engagement reminder is sent, in the device's
  /// current time zone (saved with it).
  Future<void> setDailyReminderTime(ReminderTime time);

  /// Saves [timeZone] as the user's time zone if it differs from the stored
  /// one. Does nothing for a user with no settings document yet.
  Future<void> syncTimeZone(String timeZone);

  Future<void> followThread(String threadId);
  Future<void> unfollowThread(String threadId);
}

/// The device's current time zone as an IANA name (`America/Halifax`), or
/// null if the platform can't tell.
abstract class IDeviceTimeZone {
  Future<String?> current();
}
