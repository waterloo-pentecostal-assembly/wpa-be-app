import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/notification_settings/notification_settings_cubit.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeNotificationSettingsService service;
  late NotificationSettingsCubit cubit;

  setUp(() async {
    service = FakeNotificationSettingsService();
    cubit = NotificationSettingsCubit(service);
    await cubit.load();
  });

  tearDown(() => cubit.close());

  test('setDailyReminderTime saves the time', () async {
    await cubit.setDailyReminderTime(const ReminderTime(7, 30));

    expect(cubit.state.settings!.dailyReminderTime, const ReminderTime(7, 30));
    expect(service.settings.dailyReminderTime, const ReminderTime(7, 30));
    expect(cubit.state.errorMessage, isNull);
  });

  test('setDailyReminderTime shows the new time before the write finishes',
      () async {
    final future = cubit.setDailyReminderTime(const ReminderTime(21, 0));
    expect(cubit.state.settings!.dailyReminderTime, const ReminderTime(21, 0));
    await future;
  });

  test('setDailyReminderTime reverts and shows an error when the write fails',
      () async {
    service.failOn('setDailyReminderTime');

    await cubit.setDailyReminderTime(const ReminderTime(7, 30));

    expect(cubit.state.settings!.dailyReminderTime, ReminderTime.defaultTime);
    expect(cubit.state.errorMessage, 'Unable to change the reminder time');
  });

  test('picking the current time writes nothing', () async {
    await cubit.setDailyReminderTime(ReminderTime.defaultTime);

    expect(service.callCount('setDailyReminderTime'), 0);
  });
}
