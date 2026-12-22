import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';
import 'package:wpa_app/application/authentication/change_email_cubit.dart';
import 'package:wpa_app/application/authentication/email_sign_in_cubit.dart';
import 'package:wpa_app/application/authentication/finish_sign_up_cubit.dart';
import 'package:wpa_app/application/links/links_cubit.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/exceptions.dart';
import 'package:wpa_app/domain/links/entities.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/auth/change_email_page.dart';
import 'package:wpa_app/presentation/features/auth/pending_page.dart';
import 'package:wpa_app/presentation/features/auth/sign_in_page.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late FakeSession session;
  late FakeAuthenticationFacade facade;
  late AuthenticationCubit auth;
  late _MockNavigator navigator;
  late FakeLinksRepository links;

  // Created inside each test so stream events run in the test's fake-async
  // zone.
  void init() {
    session = FakeSession();
    facade = FakeAuthenticationFacade(session: session);
    auth = AuthenticationCubit(facade, session);
    navigator = _MockNavigator();
    links = FakeLinksRepository();
    addTearDown(() async {
      await auth.close();
      await session.dispose();
    });
  }

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view
      ..physicalSize = const Size(500, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: navigator,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider(create: (_) => LinksCubit(links)..load()),
            BlocProvider(
              create: (_) => AppearanceCubit(InMemoryAppearanceSettings()),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => page),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder submit() => find.byKey(const Key('auth-submit'));

  bool enabled(WidgetTester tester, Finder finder) =>
      tester.widget<PrimaryButton>(finder).onPressed != null;

  group('sign in', () {
    Widget page() => BlocProvider(
          create: (_) => EmailSignInCubit(facade),
          child: const SignInPage(),
        );

    testWidgets('email, then the code signs in', (tester) async {
      init();
      await pump(tester, page());
      expect(find.text('Welcome.'), findsOneWidget);
      expect(find.textContaining('A pastor approves new accounts'),
          findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('email-field')), 'jane@example.com');
      await tester.pump();
      await tester.tap(submit());
      await tester.pumpAndSettle();

      expect(facade.lastEmail?.value, 'jane@example.com');
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.text('Enter the 6-digit code we sent to jane@example.com.'),
          findsOneWidget);
      expect(find.textContaining('Resend code in'), findsOneWidget);
      expect(find.textContaining('spam'), findsOneWidget);

      // Six digits submit by themselves.
      await tester.enterText(find.byKey(const Key('code-field')), '123456');
      await tester.pumpAndSettle();
      expect(facade.lastCode?.value, '123456');
      expect(auth.state.status, AuthStatus.authenticated);
    });

    testWidgets('a wrong code shows why and clears the field', (tester) async {
      init();
      facade.verifyError = const AuthenticationException(
        code: AuthenticationExceptionCode.codeIncorrect,
        message: "That code isn't right.",
        details: 4,
      );
      await pump(tester, page());
      await tester.enterText(
          find.byKey(const Key('email-field')), 'jane@example.com');
      await tester.pump();
      await tester.tap(submit());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('code-field')), '111111');
      await tester.pumpAndSettle();

      expect(find.text("That code isn't right. 4 tries left."), findsOneWidget);
      expect(
          tester
              .widget<TextField>(find.byKey(const Key('code-field')))
              .controller!
              .text,
          '');
    });

    testWidgets('an invalid email shows an error after leaving the field',
        (tester) async {
      init();
      await pump(tester, page());
      await tester.enterText(find.byKey(const Key('email-field')), 'jane@');
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsNothing);
      expect(enabled(tester, submit()), isFalse);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
    });

    testWidgets('use a different email goes back', (tester) async {
      init();
      await pump(tester, page());
      await tester.enterText(
          find.byKey(const Key('email-field')), 'jane@example.com');
      await tester.pump();
      await tester.tap(submit());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('different-email')));
      await tester.pumpAndSettle();
      expect(find.text('Welcome.'), findsOneWidget);
    });
  });

  group('pending', () {
    Widget page() => BlocProvider(
          create: (_) => FinishSignUpCubit(facade),
          child: const PendingPage(),
        );

    testWidgets('a new account gives its name and starts waiting',
        (tester) async {
      init();
      facade.status =
          const ProfileMissing(id: 'user-1', email: 'jane@example.com');
      await auth.checkAuthentication();
      await pump(tester, page());

      expect(find.text("What's your name?"), findsOneWidget);
      expect(find.textContaining('jane@example.com'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('first-name-field')), 'Jane');
      await tester.enterText(find.byKey(const Key('last-name-field')), 'Doe');
      await tester.pump();
      await tester.tap(submit());
      await tester.pumpAndSettle();

      expect(facade.lastFirstName?.value, 'Jane');
      expect(auth.state.status, AuthStatus.awaitingApproval);
      expect(find.text('Almost there, Jane.'), findsOneWidget);
    });

    testWidgets('waiting explains the approval and offers change email',
        (tester) async {
      init();
      facade.status = const AwaitingApproval(PendingAccount(
        id: 'user-1',
        firstName: 'Jane',
        lastName: 'Doe',
        email: 'jane@example.com',
      ));
      await auth.checkAuthentication();
      await pump(tester, page());

      expect(find.text('Almost there, Jane.'), findsOneWidget);
      expect(find.text('Account created'), findsOneWidget);
      expect(find.text('Waiting for approval'), findsOneWidget);
      expect(
          find.textContaining("We'll send you a notification"), findsOneWidget);
      expect(submit(), findsNothing);

      await tester.tap(find.byKey(const Key('change-email')));
      verify(() => navigator.openChangeEmail()).called(1);

      await tester.tap(find.byKey(const Key('sign-out')));
      // The router leaves this screen; here it shows a spinner.
      await tester.pump();
      await tester.pump();
      expect(facade.calls, contains('signOut'));
      expect(auth.state.status, AuthStatus.unauthenticated);
    });

    testWidgets('not approved points to the church office', (tester) async {
      init();
      links.links = const AppLinks(helpEmail: 'office@wpa.church');
      facade.status = const AwaitingApproval(PendingAccount(
        id: 'user-1',
        firstName: 'Jane',
        lastName: 'Doe',
        email: 'jane@example.com',
      ));
      await auth.checkAuthentication();
      facade
          .watch(const ProfileMissing(id: 'user-1', email: 'jane@example.com'));
      await pump(tester, page());

      expect(auth.state.status, AuthStatus.notApproved);
      expect(find.text("Your sign-up wasn't approved"), findsOneWidget);
      expect(find.text('Contact the church office'), findsOneWidget);
    });
  });

  group('change email', () {
    Widget page() => BlocProvider(
          create: (_) => ChangeEmailCubit(facade),
          child: const ChangeEmailPage(),
        );

    testWidgets('confirms the new email with a code, then closes',
        (tester) async {
      init();
      await auth.checkAuthentication();
      await pump(tester, page());
      expect(find.text('Change your email'), findsOneWidget);
      expect(find.textContaining('user-1@example.com'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('new-email-field')), 'new@example.com');
      await tester.pump();
      await tester.tap(submit());
      await tester.pumpAndSettle();
      expect(find.text('Check your new email'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('code-field')), '654321');
      await tester.pumpAndSettle();

      expect(facade.calls, contains('confirmEmailChange'));
      expect(find.byType(ChangeEmailPage), findsNothing);
      expect(find.text('Your email is now new@example.com'), findsOneWidget);
      expect(auth.state.user?.email, 'new@example.com');
      await tester.pump(const Duration(seconds: 4));
    });
  });
}
