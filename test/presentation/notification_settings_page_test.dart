import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/notification_settings/notification_settings_cubit.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/profile/notification_settings_page.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeNotificationSettingsService service;

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: BlocProvider(
        create: (_) => NotificationSettingsCubit(service)..load(),
        child: const NotificationSettingsPage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final row = find.byKey(const Key('reminder-time-row'));

  setUp(() => service = FakeNotificationSettingsService(
      buildNotificationSettings(dailyReminderTime: const ReminderTime(7, 0))));

  testWidgets('shows the reminder time under the daily reminder switch',
      (tester) async {
    await pumpPage(tester);

    expect(find.text("Skipped on days you've already engaged"), findsOneWidget);
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('7:00 AM')),
        findsOneWidget);
  });

  testWidgets('hides the time while the reminder is off', (tester) async {
    service = FakeNotificationSettingsService(buildNotificationSettings(
        enabled: false, dailyReminderTime: const ReminderTime(7, 0)));
    await pumpPage(tester);

    expect(row, findsNothing);
  });

  testWidgets('picking a time on the wheel and saving stores it',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Reminder time'), findsOneWidget);

    // Three rows down: 7:00 -> 8:30.
    await tester.drag(
        find.byKey(const Key('reminder-time-wheel')), const Offset(0, -44 * 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(service.settings.dailyReminderTime, const ReminderTime(8, 30));
    expect(find.descendant(of: row, matching: find.text('8:30 AM')),
        findsOneWidget);
  });

  testWidgets('dismissing the picker keeps the time', (tester) async {
    await pumpPage(tester);

    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.drag(
        find.byKey(const Key('reminder-time-wheel')), const Offset(0, -44 * 3));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(service.callCount('setDailyReminderTime'), 0);
    expect(find.descendant(of: row, matching: find.text('7:00 AM')),
        findsOneWidget);
  });
}
