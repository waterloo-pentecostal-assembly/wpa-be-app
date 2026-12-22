import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/app/router/app_router.dart';
import 'package:wpa_app/app/router/deep_links.dart';
import 'package:wpa_app/app/router/routes.dart';
import 'package:wpa_app/application/audio_player/audio_player_cubit.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';
import 'package:wpa_app/application/links/links_cubit.dart';
import 'package:wpa_app/application/notifications/notifications_cubit.dart';
import 'package:wpa_app/domain/audio/entities.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/interfaces.dart';
import 'package:wpa_app/domain/links/interface.dart';
import 'package:wpa_app/domain/notifications/entities.dart';
import 'package:wpa_app/infrastructure/session/app_session.dart';
import 'package:wpa_app/presentation/features/audio/mini_player.dart';
import 'package:wpa_app/presentation/features/shell/app_shell.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart' show FakeAudioPlayer;

class _MockFacade extends Mock implements IAuthenticationFacade {}

class _MockLinks extends Mock implements ILinksRepository {}

class _MockNavigator extends Mock implements AppNavigator {}

LocalUser _user({bool admin = false}) => LocalUser(
      id: 'u1',
      firstName: 'Ada',
      lastName: 'L',
      email: 'ada@example.com',
      reports: 0,
      thumbnailUrl: null,
      thumbnail: null,
      isAdmin: admin,
      isVerified: true,
    );

Widget _stub(String name, {List<(String, String)> links = const []}) => Builder(
      builder: (context) => Scaffold(
        body: Column(
          children: [
            Text(name),
            for (final (label, location) in links)
              TextButton(
                onPressed: () => GoRouter.of(context).push(location),
                child: Text(label),
              ),
          ],
        ),
      ),
    );

/// The Community tab's root: counts how often it is created, to show that
/// switching sections keeps it.
class _CommunityStub extends StatefulWidget {
  const _CommunityStub(this.route);

  static int created = 0;

  final CommunityRoute route;

  @override
  State<_CommunityStub> createState() => _CommunityStubState();
}

class _CommunityStubState extends State<_CommunityStub> {
  @override
  void initState() {
    super.initState();
    _CommunityStub.created++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            const Text('community'),
            Text('section ${widget.route.section.name} '
                '${widget.route.tab.name}'),
            TextButton(
              onPressed: () =>
                  GoRouter.of(context).push('/community/groups/G1'),
              child: const Text('open group'),
            ),
          ],
        ),
      );
}

RouteScreens _stubScreens() => RouteScreens(
      splash: () => _stub('splash'),
      signIn: () => _stub('sign in'),
      pending: () => _stub('pending'),
      changeEmail: () => _stub('change email'),
      engageHome: () => _stub('engage home', links: [
        ('open series', '/engage/series'),
        ('open devotional', '/community/devotionals/D1'),
      ]),
      allBibleSeries: () => _stub('all series'),
      bibleSeriesDetail: (r) => _stub('series ${r.seriesId}'),
      contentDetail: (r) => _stub('content ${r.contentId}'),
      forum: (r) => _stub('forum ${r.forumId}'),
      threadDetail: (r) =>
          _stub('thread ${r.threadId} focus ${r.focusCommentId}'),
      community: _CommunityStub.new,
      devotional: (r) => _stub('devotional ${r.devotionalId}'),
      challengeGroup: (r) => _stub('group ${r.groupId}', links: [
        ('invite', '/community/groups/${r.groupId}/invite'),
      ]),
      inviteMembers: (r) => _stub('invite ${r.groupId}'),
      profile: () => _stub('profile', links: [
        ('settings', '/profile/notification-settings'),
        ('notes', '/profile/bible-notes'),
        ('report', '/profile/report-problem'),
      ]),
      notificationSettings: () => _stub('notification settings'),
      reportProblem: () => _stub('report problem'),
      bibleNotes: () => _stub('bible notes',
          links: [('open reading', '/engage/series/s1/content/c1')]),
      adminHome: () => _stub('admin home'),
      userVerification: () => _stub('user verification'),
      prayerRequestApproval: () => _stub('prayer approval'),
      testimonyApproval: () => _stub('testimony approval'),
    );

void main() {
  late AppSession session;
  late _MockFacade facade;
  late AuthenticationCubit auth;
  late GoRouter router;
  late AudioPlayerCubit audio;
  late StreamController<AccountStatus> accounts;

  // Created inside each test so stream events run in the test's fake-async
  // zone.
  void createApp() {
    accounts = StreamController<AccountStatus>.broadcast();
    addTearDown(accounts.close);
    session = AppSession();
    facade = _MockFacade();
    when(() => facade.accountChanges).thenAnswer((_) => accounts.stream);
    auth = AuthenticationCubit(facade, session);
    router = buildAppRouter(auth: auth, screens: _stubScreens());
    audio = AudioPlayerCubit(FakeAudioPlayer());
    addTearDown(() {
      router.dispose();
      auth.close();
      audio.close();
    });
  }

  Future<void> pumpApp(WidgetTester tester,
      {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    createApp();
    final links = _MockLinks();
    when(links.getLinks).thenThrow(Exception('offline'));
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: _MockNavigator(),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider(create: (_) => LinksCubit(links)),
            BlocProvider.value(value: audio),
            BlocProvider(
              create: (_) =>
                  NotificationsCubit(const Stream<PushNotification>.empty()),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, {bool admin = false}) async {
    session.update(_user(admin: admin));
    await tester.pumpAndSettle();
  }

  testWidgets('splash -> sign in when unauthenticated', (tester) async {
    await pumpApp(tester);
    when(facade.loadAccount).thenThrow(Exception('none'));
    expect(find.text('splash'), findsOneWidget);
    await auth.checkAuthentication();
    await tester.pumpAndSettle();
    expect(find.text('sign in'), findsOneWidget);
  });

  testWidgets(
      'signing in shows the Engage tab; no Admin for non-admins, no Give',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    expect(find.text('engage home'), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Give'), findsNothing);
  });

  testWidgets('the mini player shows on every tab, not over the keyboard',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester, admin: true);
    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(find.text('Sermon'), findsNothing);

    await audio.play(const AudioTrack(id: 't', url: 'u', title: 'Sermon'));
    await tester.pumpAndSettle();
    expect(find.text('Sermon'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Sermon'), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.byType(MiniPlayer), findsNothing);
  });

  testWidgets('an unknown location falls back to the Engage root',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    router.go('/no-such-page');
    await tester.pumpAndSettle();
    expect(find.text('engage home'), findsOneWidget);
  });

  testWidgets('tab switching keeps each branch stack; re-tap returns to root',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester, admin: true);

    await tester.tap(find.text('open series'));
    await tester.pumpAndSettle();
    expect(find.text('all series'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('profile'), findsOneWidget);

    // Switching back restores the Engage stack.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('all series'), findsOneWidget);

    // Re-tapping the active tab returns to its root.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('engage home'), findsOneWidget);

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('admin home'), findsOneWidget);
  });

  testWidgets('the Community tab keeps its stack and opens groups',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    expect(find.text('Community'), findsOneWidget);

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('community'), findsOneWidget);

    await tester.tap(find.text('open group'));
    await tester.pumpAndSettle();
    expect(find.text('group G1'), findsOneWidget);
    await tester.tap(find.text('invite'));
    await tester.pumpAndSettle();
    expect(find.text('invite G1'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('profile'), findsOneWidget);

    // Switching back restores the Community stack; re-tap returns to root.
    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('invite G1'), findsOneWidget);
    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('community'), findsOneWidget);

    // Back from a group returns to the Community root.
    await tester.tap(find.text('open group'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('community'), findsOneWidget);
  });

  testWidgets('a nudge notification opens the group', (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    router.go(locationForNotification(
            {'notificationType': 'challengeGroupNudge', 'groupId': 'G7'})!
        .toString());
    await tester.pumpAndSettle();
    expect(find.text('group G7'), findsOneWidget);
  });

  testWidgets('admins see every tab, Admin last', (tester) async {
    await pumpApp(tester);
    await signIn(tester, admin: true);
    final labels = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((d) => d.label)
        .toList();
    expect(labels, ['Home', 'Community', 'Profile', 'Admin']);
  });

  testWidgets('bible notes open from profile and link to a reading',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('notes'));
    await tester.pumpAndSettle();
    expect(find.text('bible notes'), findsOneWidget);

    await tester.tap(find.text('open reading'));
    await tester.pumpAndSettle();
    expect(find.text('content c1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('bible notes'), findsOneWidget);
  });

  testWidgets('report a problem opens from profile; back returns',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('report'));
    await tester.pumpAndSettle();
    expect(find.text('report problem'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('profile'), findsOneWidget);
  });

  testWidgets('signing out returns to sign in', (tester) async {
    await pumpApp(tester);
    when(facade.signOut).thenAnswer((_) async {});
    await signIn(tester);
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('sign in'), findsOneWidget);
  });

  testWidgets('deep links open their screen', (tester) async {
    await pumpApp(tester);
    await signIn(tester, admin: true);

    router.go(locationForNotification({
      'notificationType': 'newForumComment',
      'forumId': 'f1',
      'threadId': 't1',
      'commentId': 'c9',
    })!
        .toString());
    await tester.pumpAndSettle();
    expect(find.text('thread t1 focus c9'), findsOneWidget);

    router.go(
        locationForNotification({'notificationType': 'prayerRequestPrayed'})!
            .toString());
    await tester.pumpAndSettle();
    expect(find.text('section prayer mine'), findsOneWidget);

    router.go(locationForNotification({'notificationType': 'userSignUp'})!
        .toString());
    await tester.pumpAndSettle();
    expect(find.text('user verification'), findsOneWidget);
  });

  testWidgets('switching Community sections keeps the tab\'s page',
      (tester) async {
    _CommunityStub.created = 0;
    await pumpApp(tester);
    await signIn(tester);

    router.go('/community?section=prayer');
    await tester.pumpAndSettle();
    expect(find.text('section prayer all'), findsOneWidget);
    router.go('/community?section=testimonies&tab=closed');
    await tester.pumpAndSettle();
    expect(find.text('section testimonies closed'), findsOneWidget);
    router.go('/community');
    await tester.pumpAndSettle();
    expect(find.text('section groups all'), findsOneWidget);

    expect(_CommunityStub.created, 1);
  });

  testWidgets('the former prayer request and testimony screens redirect',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);

    router.go('/engage/prayer-requests?tab=closed');
    await tester.pumpAndSettle();
    expect(find.text('section prayer closed'), findsOneWidget);

    router.go('/engage/testimonies');
    await tester.pumpAndSettle();
    expect(find.text('section testimonies all'), findsOneWidget);
  });

  testWidgets('a devotional opened from Home goes back to Home',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.text('open devotional'));
    await tester.pumpAndSettle();
    expect(find.text('devotional D1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('engage home'), findsOneWidget);
  });

  testWidgets('admin deep links fall back to Engage for non-admins',
      (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    router.go(locationForNotification(
            {'notificationType': 'newTestimonyForApproval'})!
        .toString());
    await tester.pumpAndSettle();
    expect(find.text('engage home'), findsOneWidget);
  });

  testWidgets('a cold-start deep link is opened after authentication',
      (tester) async {
    await pumpApp(tester);
    router.go('/engage/series/s7');
    await tester.pumpAndSettle();
    expect(find.text('splash'), findsOneWidget);
    await signIn(tester);
    expect(find.text('series s7'), findsOneWidget);
  });

  testWidgets('five tabs fit a narrow phone', (tester) async {
    await pumpApp(tester, size: const Size(320, 640));
    await signIn(tester, admin: true);
    expect(tester.takeException(), isNull);
    expect(find.text('Community'), findsOneWidget);
  });

  testWidgets('wide windows use a navigation rail', (tester) async {
    await pumpApp(tester, size: const Size(1024, 768));
    await signIn(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
