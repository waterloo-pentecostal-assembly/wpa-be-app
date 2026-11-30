import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';
import 'package:wpa_app/application/bug_reports/bug_report_cubit.dart';
import 'package:wpa_app/application/links/links_cubit.dart';
import 'package:wpa_app/application/profile/profile_cubit.dart';
import 'package:wpa_app/domain/bug_reports/entities.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/profile/profile_page.dart';
import 'package:wpa_app/presentation/features/profile/report_problem_page.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late FakeBugReportRepository repository;
  late FakeDiagnosticsCollector diagnostics;

  setUp(() {
    repository = FakeBugReportRepository();
    diagnostics = FakeDiagnosticsCollector();
  });

  /// Opens the page over a "Profile home" route, so closing it shows.
  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = BugReportCubit(
      repository: repository,
      diagnostics: diagnostics,
    );
    unawaited(cubit.load());
    addTearDown(cubit.close);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: navigator,
      home: const Scaffold(body: Text('Profile home')),
    ));
    navigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const ReportProblemPage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  PrimaryButton sendButton(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byType(PrimaryButton));

  Finder description() => find.byKey(const Key('bug-report-description'));

  testWidgets('Send report is enabled once something is written',
      (tester) async {
    await pumpPage(tester);
    expect(find.text('Report a Problem'), findsOneWidget);
    for (final label in [
      'Something isn’t working',
      'Something looks wrong',
      'The app crashed or froze',
      'Something else',
    ]) {
      expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
    }
    expect(sendButton(tester).onPressed, isNull);

    await tester.enterText(description(), 'The audio stops');
    await tester.pump();
    expect(sendButton(tester).onPressed, isNotNull);
  });

  testWidgets('sends the report, thanks the user and closes', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Something looks wrong'));
    await tester.enterText(description(), '  Buttons overlap  ');
    await tester.pump();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();

    expect(
        repository.sent.single.$1,
        const BugReport(
          category: BugReportCategory.looksWrong,
          description: 'Buttons overlap',
        ));
    expect(repository.sent.single.$2, kFakeDiagnostics);
    expect(find.text(kBugReportSentMessage), findsOneWidget);
    expect(find.text('Profile home'), findsOneWidget);
    expect(find.byType(ReportProblemPage), findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a failure says so and keeps what was written', (tester) async {
    repository.failOn('submit');
    await pumpPage(tester);
    await tester.enterText(description(), 'Crashes on open');
    await tester.pump();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();

    expect(find.text('Fake failure'), findsOneWidget);
    expect(find.byType(ReportProblemPage), findsOneWidget);
    expect(find.text('Crashes on open'), findsOneWidget);
    expect(sendButton(tester).onPressed, isNotNull);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('lists what is sent with the report', (tester) async {
    await pumpPage(tester);
    expect(find.text('Sent with your report'), findsOneWidget);
    expect(find.text(kFakeDiagnostics.summary), findsOneWidget);
    expect(find.text('iPhone 16 Pro'), findsNothing);

    await tester.tap(find.text('Sent with your report'));
    await tester.pumpAndSettle();
    expect(find.text('DEVICE'), findsOneWidget);
    expect(find.text('RECENT ACTIVITY'), findsOneWidget);
    expect(find.text('OS version'), findsOneWidget);
    expect(find.text('iPhone 16 Pro'), findsOneWidget);
    expect(find.text('Is physical device'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('/profile/report-problem\n/engage'), findsOneWidget);

    await tester.tap(find.text('Sent with your report'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 16 Pro'), findsNothing);
  });

  testWidgets('Profile → Report a Problem opens the form', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final navigator = _MockNavigator();
    final session = FakeSession(buildUser());
    final profile = ProfileCubit(FakeUserProfileRepository(session), session);
    final auth = AuthenticationCubit(FakeAuthenticationFacade(), session);
    final links = LinksCubit(FakeLinksRepository());
    final appearance = AppearanceCubit(InMemoryAppearanceSettings());
    addTearDown(profile.close);
    addTearDown(auth.close);
    addTearDown(links.close);
    addTearDown(appearance.close);
    await tester.pumpWidget(RepositoryProvider<AppNavigator>.value(
      value: navigator,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: profile),
          BlocProvider.value(value: auth),
          BlocProvider.value(value: links),
          BlocProvider.value(value: appearance),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const ProfilePage(appVersion: '3.0.1'),
        ),
      ),
    ));
    await tester.ensureVisible(find.text('Report a Problem'));
    await tester.tap(find.text('Report a Problem'));
    verify(navigator.openReportProblem).called(1);
  });
}
