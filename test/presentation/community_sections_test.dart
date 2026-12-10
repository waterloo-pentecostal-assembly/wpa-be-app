import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/challenge_groups/community_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/community_posts/post_list_cubit.dart';
import 'package:wpa_app/application/devotionals/devotional_detail_cubit.dart';
import 'package:wpa_app/application/devotionals/devotionals_cubit.dart';
import 'package:wpa_app/application/prayer_requests/prayer_requests_cubits.dart';
import 'package:wpa_app/application/testimonies/testimonies_cubits.dart';
import 'package:wpa_app/domain/prayer_requests/entities.dart';
import 'package:wpa_app/domain/testimonies/entities.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/community/community_page.dart';
import 'package:wpa_app/presentation/features/community_posts/post_copy.dart';
import 'package:wpa_app/presentation/features/devotionals/devotional_page.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';
import '../helpers/feature_flags.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late _MockNavigator navigator;
  late FakePrayerRequestsRepository prayers;
  late FakeTestimoniesRepository testimonies;
  late FakeDevotionalsRepository devotionals;

  setUpAll(() => registerFallbackValue(CommunitySection.groups));

  setUp(() {
    navigator = _MockNavigator();
    prayers = FakePrayerRequestsRepository();
    testimonies = FakeTestimoniesRepository();
    devotionals = FakeDevotionalsRepository();
  });

  Future<void> pumpCommunity(
    WidgetTester tester, {
    Iterable<Feature> features = Feature.values,
    CommunitySection section = CommunitySection.groups,
    PostsTab tab = PostsTab.all,
    Size size = const Size(390, 1600),
    int pageSize = AllPostsCubit.defaultPageSize,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final events = AppEventBus();
    addTearDown(events.dispose);
    final prayerActions = PrayerRequestActions(
      repository: prayers,
      analytics: FakeAnalytics(),
      events: events,
    );
    final testimonyActions = TestimonyActions(
      repository: testimonies,
      analytics: FakeAnalytics(),
      events: events,
    );
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: navigator,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => featureFlagsCubitFor(enabled: features),
            ),
            BlocProvider(
              create: (_) => CommunityCubit(
                challengeGroupsRepository: FakeChallengeGroupsRepository(),
                analytics: FakeAnalytics(),
                session: FakeSession(buildUser()),
              ),
            ),
            BlocProvider<AllPostsCubit<PrayerRequest>>(
              create: (_) => AllPrayerRequestsCubit(
                actions: prayerActions,
                events: events,
                pageSize: pageSize,
              )..load(),
            ),
            BlocProvider<MyPostsCubit<PrayerRequest>>(
              create: (_) =>
                  MyPrayerRequestsCubit(actions: prayerActions, events: events)
                    ..load(),
            ),
            BlocProvider<MyClosedPostsCubit<PrayerRequest>>(
              create: (_) => MyAnsweredPrayerRequestsCubit(
                actions: prayerActions,
                events: events,
              )..load(),
            ),
            BlocProvider<AllPostsCubit<Testimony>>(
              create: (_) => AllTestimoniesCubit(
                actions: testimonyActions,
                events: events,
              )..load(),
            ),
            BlocProvider<MyPostsCubit<Testimony>>(
              create: (_) =>
                  MyTestimoniesCubit(actions: testimonyActions, events: events)
                    ..load(),
            ),
            BlocProvider<MyClosedPostsCubit<Testimony>>(
              create: (_) => MyArchivedTestimoniesCubit(
                actions: testimonyActions,
                events: events,
              )..load(),
            ),
            BlocProvider(
              create: (_) => DevotionalsCubit(
                devotionalsRepository: devotionals,
                pageSize: pageSize,
              )..load(),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: CommunityPage(section: section, postsTab: tab),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  group('without the devotionals feature', () {
    testWidgets('does not offer Devotionals or read them', (tester) async {
      await pumpCommunity(tester, features: const []);
      for (final label in ['Groups', 'Prayer', 'Testimonies']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Devotionals'), findsNothing);
      expect(devotionals.callCount('getDevotionals'), 0);
    });

    testWidgets('shows the groups at the devotionals location', (tester) async {
      await pumpCommunity(
        tester,
        section: CommunitySection.devotionals,
        features: const [],
      );
      expect(find.text('My groups'), findsOneWidget);
      expect(devotionals.callCount('getDevotionals'), 0);
    });
  });

  group('section switcher', () {
    testWidgets('offers the four sections and opens the one tapped',
        (tester) async {
      await pumpCommunity(tester);
      for (final label in ['Groups', 'Prayer', 'Testimonies', 'Devotionals']) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Devotionals'));
      verify(() => navigator.openCommunity(
            section: CommunitySection.devotionals,
          )).called(1);

      // The current section is not opened again.
      await tester.tap(find.text('Groups'));
      verifyNever(
          () => navigator.openCommunity(section: any(named: 'section')));
    });

    testWidgets('sits two by two on phones and in one row on tablets',
        (tester) async {
      // Centres: a long label may wrap to two lines in the test font.
      double row(String label) => tester.getCenter(find.text(label)).dy;

      await pumpCommunity(tester);
      expect(row('Prayer'), row('Groups'));
      expect(row('Devotionals'), row('Testimonies'));
      expect(row('Testimonies'), greaterThan(row('Groups')));

      await pumpCommunity(tester, size: const Size(900, 1200));
      expect(row('Devotionals'), row('Groups'));
    });
  });

  group('prayer requests', () {
    testWidgets('All: the requests, with Pray', (tester) async {
      prayers.all = [
        buildPrayerRequest('p1', request: 'Pray for my mother'),
        buildPrayerRequest('p2', request: 'Pray for the youth retreat'),
      ];
      await pumpCommunity(tester, section: CommunitySection.prayer);

      expect(find.text('How can we pray with you?'), findsOneWidget);
      expect(find.text('Pray for my mother'), findsOneWidget);
      expect(find.text('Pray for the youth retreat'), findsOneWidget);
      expect(find.text('PRAY'), findsNWidgets(2));

      await tester.tap(find.text('PRAY').first);
      await tester.pump();
      expect(prayers.prayedIds, ['p1']);
    });

    testWidgets('the tabs open Mine and Answered', (tester) async {
      await pumpCommunity(tester, section: CommunitySection.prayer);
      for (final label in PostCopy.prayerRequests.tabs) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Mine'));
      verify(() => navigator.openPrayerRequests(tab: PostsTab.mine)).called(1);
      await tester.tap(find.text('Answered'));
      verify(() => navigator.openPrayerRequests(tab: PostsTab.closed))
          .called(1);
    });

    testWidgets('Mine shows the pending ones', (tester) async {
      prayers.mine = [
        buildPrayerRequest('m1',
            request: 'My request', isMine: true, isApproved: false),
      ];
      await pumpCommunity(
        tester,
        section: CommunitySection.prayer,
        tab: PostsTab.mine,
      );
      expect(find.text('My request'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets(
        'Mine keeps rejected ones, marked Not approved, without Mark answered',
        (tester) async {
      prayers.mine = [
        buildPrayerRequest('m1',
            request: 'Turned down',
            isMine: true,
            isApproved: false,
            isRejected: true),
      ];
      await pumpCommunity(
        tester,
        section: CommunitySection.prayer,
        tab: PostsTab.mine,
      );
      expect(find.text('Turned down'), findsOneWidget);
      expect(find.text('Not approved'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);

      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await tester.pumpAndSettle();
      expect(find.text('DELETE'), findsOneWidget);
      expect(find.text(PostCopy.prayerRequests.closeLabel), findsNothing);
    });

    testWidgets('each tab says when it is empty', (tester) async {
      for (final tab in PostsTab.values) {
        await pumpCommunity(
          tester,
          section: CommunitySection.prayer,
          tab: tab,
        );
        expect(
          find.text(PostCopy.prayerRequests.emptyFor(tab)),
          findsOneWidget,
        );
      }
      // No share prompt on Answered.
      expect(find.text('How can we pray with you?'), findsNothing);
    });

    testWidgets('All loads more near the end of the page', (tester) async {
      prayers.all = [
        for (var i = 0; i < 12; i++) buildPrayerRequest('p$i'),
      ];
      await pumpCommunity(
        tester,
        section: CommunitySection.prayer,
        size: const Size(390, 844),
        pageSize: 5,
      );
      expect(prayers.callCount('getPrayerRequests'), 1);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pump();
      await tester.pump();
      expect(prayers.callCount('getPrayerRequests'), greaterThan(1));
    });
  });

  testWidgets('testimonies: the cards, with Amen', (tester) async {
    testimonies.all = [buildTestimony('t1', request: 'God provided a job.')];
    await pumpCommunity(tester, section: CommunitySection.testimonies);
    expect(find.text('Where have you seen God at work?'), findsOneWidget);
    expect(find.text('God provided a job.'), findsOneWidget);
    expect(find.text('AMEN'), findsOneWidget);
  });

  testWidgets('testimonies: an empty state', (tester) async {
    await pumpCommunity(tester, section: CommunitySection.testimonies);
    expect(find.text(PostCopy.testimonies.emptyAll), findsOneWidget);
  });

  group('devotionals', () {
    testWidgets('the latest devotionals, which open on tap', (tester) async {
      devotionals.all = [
        buildDevotional('d1'),
        buildDevotional(
          'd2',
          title: 'Faithfulness in the small things',
          reference: 'Luke 16:10',
          author: null,
        ),
      ];
      await pumpCommunity(tester, section: CommunitySection.devotionals);

      expect(find.text('Devotionals for the journey'), findsOneWidget);
      expect(find.text('Pause, read, reflect'), findsOneWidget);
      expect(find.text('Meeting God in the quiet'), findsOneWidget);
      expect(find.text('Maya Roberts'), findsOneWidget);
      expect(find.text('PSALM 46:10'), findsOneWidget);
      expect(find.text('LUKE 16:10'), findsOneWidget);
      expect(find.text('Read devotional'), findsNWidgets(2));
      // Reading only: nothing to submit.
      expect(find.textContaining('Submit'), findsNothing);

      await tester.tap(find.text('Faithfulness in the small things'));
      verify(() => navigator.openDevotional('d2')).called(1);
    });

    testWidgets('says when there are none', (tester) async {
      await pumpCommunity(tester, section: CommunitySection.devotionals);
      expect(find.textContaining('No devotionals yet.'), findsOneWidget);
    });

    testWidgets('a failed load can be retried', (tester) async {
      devotionals.failOn('getDevotionals');
      await pumpCommunity(tester, section: CommunitySection.devotionals);
      expect(find.text('Fake failure'), findsOneWidget);

      devotionals
        ..succeedOn('getDevotionals')
        ..all = [buildDevotional('d1')];
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.text('Meeting God in the quiet'), findsOneWidget);
    });
  });

  group('devotional page', () {
    Future<void> pumpPage(WidgetTester tester, String id) async {
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => DevotionalDetailCubit(
            devotionalId: id,
            devotionalsRepository: devotionals,
          )..load(),
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const DevotionalPage(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows the writer, date, reference and reflection',
        (tester) async {
      devotionals.all = [
        buildDevotional(
          'd1',
          body: 'Be still.\n\nAnd know that I am God.',
          publishedAt: DateTime(2026, 11, 20),
        ),
      ];
      await pumpPage(tester, 'd1');

      expect(find.text('Meeting God in the quiet'), findsOneWidget);
      expect(find.text('COMMUNITY DEVOTIONAL'), findsOneWidget);
      expect(find.text('Maya Roberts'), findsOneWidget);
      expect(find.text('20 NOV, 2026'), findsOneWidget);
      expect(find.text('PSALM 46:10'), findsOneWidget);
      expect(find.text('Be still.\n\nAnd know that I am God.'), findsOneWidget);
    });

    testWidgets('one that is gone says so', (tester) async {
      await pumpPage(tester, 'gone');
      expect(
          find.text('This devotional is no longer available'), findsOneWidget);
      expect(find.text('Devotional'), findsOneWidget);
    });
  });
}
