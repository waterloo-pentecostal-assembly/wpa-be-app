// Smoke tests: every feature screen renders with real cubits (mocked
// repositories) at phone and tablet widths without layout exceptions.
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/admin/admin_queue_cubit.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/application/audio_player/audio_player_cubit.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';
import 'package:wpa_app/application/authentication/email_sign_in_cubit.dart';
import 'package:wpa_app/application/bible/bible_notes_cubit.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/bible_series/all_bible_series_cubit.dart';
import 'package:wpa_app/application/bible_series/bible_series_detail_cubit.dart';
import 'package:wpa_app/application/bug_reports/bug_report_cubit.dart';
import 'package:wpa_app/application/challenge_groups/challenge_group_cubit.dart';
import 'package:wpa_app/application/challenge_groups/community_cubit.dart';
import 'package:wpa_app/application/challenge_groups/find_groups_cubit.dart';
import 'package:wpa_app/application/challenge_groups/invite_members_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/community_posts/post_list_cubit.dart';
import 'package:wpa_app/application/completions/content_detail_cubit.dart';
import 'package:wpa_app/application/devotionals/devotional_detail_cubit.dart';
import 'package:wpa_app/application/devotionals/devotionals_cubit.dart';
import 'package:wpa_app/application/engage/engage_home_cubit.dart';
import 'package:wpa_app/application/featured_content/featured_content_cubit.dart';
import 'package:wpa_app/application/featured_content/featured_content_detail_cubit.dart';
import 'package:wpa_app/application/forum/forum_cubit.dart';
import 'package:wpa_app/application/forum/thread_cubit.dart';
import 'package:wpa_app/application/links/links_cubit.dart';
import 'package:wpa_app/application/notification_settings/notification_settings_cubit.dart';
import 'package:wpa_app/application/notifications/notifications_cubit.dart';
import 'package:wpa_app/application/prayer_requests/prayer_requests_cubits.dart';
import 'package:wpa_app/application/profile/profile_cubit.dart';
import 'package:wpa_app/application/testimonies/testimonies_cubits.dart';
import 'package:wpa_app/domain/achievements/entities.dart';
import 'package:wpa_app/domain/achievements/interfaces.dart';
import 'package:wpa_app/domain/admin/interfaces.dart';
import 'package:wpa_app/domain/appearance/entities.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/interfaces.dart';
import 'package:wpa_app/domain/bible/entities.dart';
import 'package:wpa_app/domain/bible_series/entities.dart';
import 'package:wpa_app/domain/bible_series/interfaces.dart';
import 'package:wpa_app/domain/common/analytics.dart';
import 'package:wpa_app/domain/common/paging.dart';
import 'package:wpa_app/domain/completions/interfaces.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';
import 'package:wpa_app/domain/forum/entities.dart';
import 'package:wpa_app/domain/forum/interfaces.dart';
import 'package:wpa_app/domain/links/entities.dart';
import 'package:wpa_app/domain/links/interface.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';
import 'package:wpa_app/domain/notification_settings/interfaces.dart';
import 'package:wpa_app/domain/notifications/entities.dart';
import 'package:wpa_app/domain/prayer_requests/entities.dart';
import 'package:wpa_app/domain/prayer_requests/interfaces.dart';
import 'package:wpa_app/domain/testimonies/entities.dart';
import 'package:wpa_app/domain/user_profile/entities.dart';
import 'package:wpa_app/domain/user_profile/interfaces.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';
import 'package:wpa_app/infrastructure/session/app_session.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/admin/admin_home_page.dart';
import 'package:wpa_app/presentation/features/admin/admin_queue_page.dart';
import 'package:wpa_app/presentation/features/auth/sign_in_page.dart';
import 'package:wpa_app/presentation/features/bible_notes/bible_notes_page.dart';
import 'package:wpa_app/presentation/features/bible_series/all_bible_series_page.dart';
import 'package:wpa_app/presentation/features/bible_series/bible_series_detail_page.dart';
import 'package:wpa_app/presentation/features/bible_series/content_detail_page.dart';
import 'package:wpa_app/presentation/features/community/challenge_group_page.dart';
import 'package:wpa_app/presentation/features/community/community_page.dart';
import 'package:wpa_app/presentation/features/community/find_groups_page.dart';
import 'package:wpa_app/presentation/features/community/invite_members_page.dart';
import 'package:wpa_app/presentation/features/devotionals/devotional_page.dart';
import 'package:wpa_app/presentation/features/engage/engage_home_page.dart';
import 'package:wpa_app/presentation/features/engage/widgets/life_together_section.dart';
import 'package:wpa_app/presentation/features/featured_content/featured_content_page.dart';
import 'package:wpa_app/presentation/features/forum/forum_page.dart';
import 'package:wpa_app/presentation/features/forum/thread_detail_page.dart';
import 'package:wpa_app/presentation/features/profile/notification_settings_page.dart';
import 'package:wpa_app/presentation/features/profile/profile_page.dart';
import 'package:wpa_app/presentation/features/profile/report_problem_page.dart';
import 'package:wpa_app/presentation/features/shell/app_shell.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart'
    show
        FakeAchievementsRepository,
        FakeAudioPlayer,
        FakeBiblePassageRepository,
        FakeBibleSeriesRepository,
        FakeBugReportRepository,
        FakeDiagnosticsCollector,
        FakeFeaturedContentRepository,
        FakeChallengeGroupsRepository,
        FakeDevotionalsRepository,
        FakeTestimoniesRepository,
        FakeUserDirectoryRepository,
        buildDevotional,
        buildTestimony,
        buildDirectoryUser,
        buildGroup,
        FakeBibleReaderRepository,
        FakeBibleVersionRepository,
        buildFeaturedVerse,
        buildPassage,
        buildPastorsEncouragement;
import '../helpers/screenshots.dart';
import '../helpers/feature_flags.dart';

class _MockNavigator extends Mock implements AppNavigator {}

class _MockFacade extends Mock implements IAuthenticationFacade {}

class _MockLinks extends Mock implements ILinksRepository {}

class _MockSeries extends Mock implements IBibleSeriesRepository {}

class _MockCompletions extends Mock implements ICompletionsRepository {}

class _MockForum extends Mock implements IForumRepository {}

class _MockSettings extends Mock implements INotificationSettingsService {}

class _MockPrayers extends Mock implements IPrayerRequestsRepository {}

class _MockAdmin extends Mock implements IAdminService {}

class _MockProfile extends Mock implements IUserProfileRepository {}

class _MockAchievements extends Mock implements IAchievementsRepository {}

class _NoopAnalytics implements IAnalytics {
  @override
  Future<void> log(String name, [Map<String, Object>? params]) async {}
}

final _now = DateTime.now();

const _user = LocalUser(
  id: 'u1',
  firstName: 'Ada',
  lastName: 'Lovelace',
  email: 'ada@example.com',
  reports: 0,
  thumbnailUrl: null,
  thumbnail: null,
  isAdmin: true,
  isVerified: true,
);

BibleSeries _series({
  String id = 's1',
  String title = 'Gospel of John',
  String subTitle = 'A month in John',
}) =>
    BibleSeries(
      id: id,
      title: title,
      subTitle: subTitle,
      imageUrl: '',
      imageGsLocation: '',
      startDate: _now.subtract(const Duration(days: 2)),
      endDate: _now.add(const Duration(days: 2)),
      isActive: true,
      isVisible: true,
      scriptureBibleId: 'bible-1',
      seriesContentSnippet: [
        for (var i = -2; i <= 2; i++)
          SeriesContentSnippet(
            date: _now.add(Duration(days: i)),
            availableContentTypes: const [
              AvailableContentType(seriesContentType: 'READ', contentId: 'r'),
              AvailableContentType(
                  seriesContentType: 'REFLECT', contentId: 'q'),
            ],
          ),
      ],
    );

SeriesContent _content() => SeriesContent(
      id: 'q',
      contentType: 'REFLECT',
      date: _now,
      title: 'Day 1',
      subTitle: '',
      body: const [
        TitleBody(text: 'Born again'),
        AudioBody(audioFileUrl: 'https://example.com/a.mp3', title: 'Listen'),
        TextBody(paragraphs: ['First paragraph.', 'Second paragraph.']),
        ScriptureBody(passageIds: ['JHN.3.16-JHN.3.17', 'PSA.23.1']),
        DividerBody(),
        QuestionBody(questions: [
          Question(question: 'What stood out?', location: [5, 0]),
        ]),
        ImageInputBody(),
        LinkBody(link: 'https://example.com', title: 'More', text: 'Open'),
        EmptyBody(),
      ],
    );

PrayerRequest _prayer(String id, {bool mine = false, String? request}) =>
    PrayerRequest(
      id: id,
      userId: mine ? 'u1' : 'u2',
      request: request ?? 'Please pray for my family ($id).',
      prayedBy: const ['u3'],
      reportedBy: const [],
      hasPrayed: false,
      hasReported: false,
      isMine: mine,
      isApproved: true,
      date: _now,
      isAnonymous: false,
      userSnippet: const UserSnippet(
        firstName: 'Grace',
        lastName: 'Hopper',
        thumbnailUrl: null,
        thumbnail: null,
      ),
      isAnswered: false,
    );

ForumThread _thread() => ForumThread(
      id: 't1',
      forumId: 's1',
      title: 'What does being born again mean?',
      authorId: 'u1',
      authorName: 'Ada Lovelace',
      createdAt: _now,
      updatedAt: _now,
      commentCount: 2,
      isFrozen: false,
      isHidden: false,
    );

Comment _comment(String id, {String? parent}) => Comment(
      id: id,
      threadId: 't1',
      body: 'Comment $id',
      authorId: 'u1',
      authorName: 'Ada Lovelace',
      createdAt: _now,
      updatedAt: _now,
      parentId: parent,
      isHidden: false,
      isDeleted: false,
      likedBy: const ['u2'],
      reportCount: 0,
    );

const _settings = NotificationSettingsEntity(
  id: 'u1',
  dailyEngagementReminder: true,
  prayers: true,
  newPrayerRequest: false,
  testimonies: true,
  newTestimony: false,
  newForumThread: true,
  forumCommentReplies: true,
  forumThreadComments: false,
  forumCommentLikes: true,
  challengeGroupNudges: true,
  challengeGroupUpdates: false,
  challengeGroupReminders: true,
  threadsFollowed: ['t1'],
);

/// Featured now: a pastor's encouragement on Matthew 11:28 (`p1`) and a
/// verse, Colossians 1:3-8 (`f1`), with their passages.
({
  FakeFeaturedContentRepository repository,
  ScriptureCubit Function(FeaturedContent) scriptureFor,
}) _featured(IBibleSeriesRepository series) {
  final encouragement = buildPastorsEncouragement(
    body: 'You do not have to carry every weight on your own today. Every '
        'burden you bring to Jesus, he is able to hold. Come to him and find '
        'rest for your soul.',
  );
  final verse = buildFeaturedVerse(
    passageId: 'COL.1.3-COL.1.8',
    reference: 'Colossians 1:3-8',
    note: 'Colossians 1:3-8 forms the traditional thanksgiving section of '
        'the letter. Paul thanks God for the faith, love and hope of the '
        'believers in Colossae, which came from the gospel they heard.',
  );
  final passages = FakeBiblePassageRepository()
    ..passages[verse.passageId] = buildPassage(
      id: verse.passageId,
      reference: verse.reference,
      verses: {
        'COL.1.3': 'We give thanks to God and the Father of our Lord Jesus '
            'Christ, praying always for you,',
        'COL.1.4': 'Since we heard of your faith in Christ Jesus, and of the '
            'love which ye have to all the saints,',
      },
    )
    ..passages[encouragement.passageId] = buildPassage(
      id: encouragement.passageId,
      reference: encouragement.reference,
      verses: {
        'MAT.11.28': 'Come unto me, all ye that labour and are heavy laden, '
            'and I will give you rest.',
      },
    );
  return (
    repository: FakeFeaturedContentRepository()
      ..current = [encouragement, verse],
    scriptureFor: (c) => ScriptureCubit(
          source: FeaturedContentScripture(featuredContentId: c.id),
          bibleSeriesRepository: series,
          biblePassageRepository: passages,
          bibleVersionRepository: FakeBibleVersionRepository(),
          bibleReaderRepository: FakeBibleReaderRepository(),
          events: AppEventBus(),
        ),
  );
}

/// The prayer request, testimony and devotional cubits of the Community tab,
/// or (with [lifeTogether]) the home screen's previews of them.
List<BlocProvider> _postProviders({bool lifeTogether = false}) {
  final events = AppEventBus();
  final prayers = _MockPrayers();
  when(() => prayers.getPrayerRequests(
        limit: any(named: 'limit'),
        after: any(named: 'after'),
      )).thenAnswer((_) async => PageResult(
        items: [
          _prayer('p1'),
          _prayer(
            'p2',
            request: 'Please pray for my mother (p2), who starts treatment '
                'next week. She is anxious about the side effects and about '
                'being away from home for so long. Pray for peace for her, '
                'wisdom for her doctors, and strength for my father, who is '
                'caring for her while working full time. We are grateful '
                'for this church family and every prayer.',
          ),
          _prayer('p3'),
        ],
        nextCursor: null,
      ));
  when(prayers.getMyPrayerRequests)
      .thenAnswer((_) async => [_prayer('p4', mine: true)]);
  when(prayers.getMyAnsweredPrayerRequests).thenAnswer((_) async => []);
  final prayerActions = PrayerRequestActions(
    repository: prayers,
    analytics: _NoopAnalytics(),
    events: events,
  );
  final testimonyActions = TestimonyActions(
    repository: FakeTestimoniesRepository()
      ..all = [
        buildTestimony('t1', request: 'God provided a job.'),
        buildTestimony('t2',
            request: 'My father is home from the hospital '
                'and recovering well. Thank you all for praying.'),
      ],
    analytics: _NoopAnalytics(),
    events: events,
  );
  final devotionals = FakeDevotionalsRepository()
    ..all = [
      buildDevotional(
        'd1',
        body: 'Stillness is not an empty pause. It is a way of making room '
            'to notice that God has been present all along.',
      ),
      buildDevotional(
        'd2',
        title: 'Faithfulness in the small things',
        reference: 'Luke 16:10',
        body: 'We often wait for a big moment to be faithful, but most of '
            'life is made of small, ordinary choices.',
        author: null,
      ),
      buildDevotional(
        'd3',
        title: 'Rest for the weary',
        reference: 'Matthew 11:28',
        body: 'Jesus does not ask the tired to try harder. He invites them '
            'to come.',
      ),
    ];
  final pageSize = lifeTogether ? kHomePreviewCount : null;
  return [
    BlocProvider<AllPostsCubit<PrayerRequest>>(
      create: (_) => AllPrayerRequestsCubit(
        actions: prayerActions,
        events: events,
        pageSize: pageSize ?? AllPostsCubit.defaultPageSize,
      )..load(),
    ),
    BlocProvider<AllPostsCubit<Testimony>>(
      create: (_) => AllTestimoniesCubit(
        actions: testimonyActions,
        events: events,
        pageSize: pageSize ?? AllPostsCubit.defaultPageSize,
      )..load(),
    ),
    BlocProvider<DevotionalsCubit>(
      create: (_) => DevotionalsCubit(
        devotionalsRepository: devotionals,
        pageSize: pageSize ?? DevotionalsCubit.defaultPageSize,
      )..load(),
    ),
    if (!lifeTogether) ...[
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
    ],
  ];
}

void main() {
  /// Whether [pumpScreen] uses the dark theme (set per group).
  var darkTheme = false;

  setUpAll(() async {
    if (kScreenshots) await loadAppFonts();
    registerFallbackValue(const NewThread(
      forumId: '',
      title: '',
      authorId: '',
      author: UserSnippet.anonymous,
    ));
  });

  /// Pumps [screen] with app-scope providers. Cubits must be created inside
  /// the test body (fake-async zone).
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required double width,
    double textScale = 1,
  }) async {
    // Screenshot mode renders inside the real shell at device-like heights.
    final height = kScreenshots
        ? kScreenshotSizes.firstWhere((s) => s.width == width).height
        : 900.0;
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final session = AppSession()..update(_user);
    final links = _MockLinks();
    when(links.getLinks).thenAnswer((_) async => const AppLinks());
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: _MockNavigator(),
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => AuthenticationCubit(_MockFacade(), session),
            ),
            BlocProvider(create: (_) => LinksCubit(links)..load()),
            BlocProvider(
              create: (_) => featureFlagsCubitFor(user: _user),
            ),
            BlocProvider(create: (_) => AudioPlayerCubit(FakeAudioPlayer())),
            BlocProvider(
              create: (_) =>
                  NotificationsCubit(const Stream<PushNotification>.empty()),
            ),
            BlocProvider(
              create: (_) => AppearanceCubit(InMemoryAppearanceSettings(
                darkTheme ? AppearanceMode.dark : AppearanceMode.light,
              )),
            ),
          ],
          child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              theme: buildAppTheme(),
              darkTheme: buildAppTheme(AppPalette.dark),
              themeMode: darkTheme ? ThemeMode.dark : ThemeMode.light,
              debugShowCheckedModeBanner: false,
              home: kScreenshots
                  ? AppShell(
                      currentBranch: 0,
                      onSelectBranch: (_, __) {},
                      isAdmin: true,
                      child: screen,
                    )
                  : screen,
            ),
          ),
        ),
      ),
    );
    // Avoid pumpAndSettle: the loading indicator animates forever.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    if (kScreenshots) {
      await captureScreenshot(
        tester,
        boundary,
        prefix: darkTheme ? 'dark_' : '',
      );
    }
  }

  // Every screen in the light and the dark theme.
  for (final dark in [false, true]) {
    group(dark ? 'dark' : 'light', () {
      setUp(() => darkTheme = dark);
      tearDown(() => darkTheme = false);
      for (final width in kScreenshots
          ? [for (final s in kScreenshotSizes) s.width]
          : [390.0, 1024.0]) {
        final w = '${width.toInt()}px';

        testWidgets('sign in ($w)', (tester) async {
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => EmailSignInCubit(_MockFacade()),
              child: const SignInPage(),
            ),
            width: width,
          );
          expect(find.text('Email address'), findsOneWidget);
          expect(find.text('Continue'), findsOneWidget);
        });

        testWidgets('engage home ($w)', (tester) async {
          final series = _MockSeries();
          final achievements = _MockAchievements();
          when(series.hasActiveBibleSeries).thenAnswer((_) async => true);
          when(() => series.getBibleSeries(
                limit: any(named: 'limit'),
                isActive: any(named: 'isActive'),
              )).thenAnswer((_) async => [_series()]);
          when(achievements.watchAchievements).thenAnswer(
              (_) => Stream.value(const Achievements(seriesProgress: 2)));
          when(achievements.getAchievements)
              .thenAnswer((_) async => const Achievements(seriesProgress: 2));
          final session = AppSession()..update(_user);
          await pumpScreen(
            tester,
            MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (_) => EngageHomeCubit(
                    bibleSeriesRepository: series,
                    achievementsRepository: achievements,
                    session: session,
                  )..load(),
                ),
                BlocProvider(
                  create: (_) {
                    final featured = _featured(series);
                    return FeaturedContentCubit(
                      featuredContentRepository: featured.repository,
                      scriptureFor: featured.scriptureFor,
                    )..load();
                  },
                ),
                ..._postProviders(lifeTogether: true),
              ],
              child: const EngageHomePage(fallbackGiveUrl: ''),
            ),
            width: width,
          );
          expect(find.textContaining(RegExp('^Good (morning|evening)')),
              findsOneWidget);
          // Built once scrolled to on phones; no layout errors once shown.
          await tester.scrollUntilVisible(
            find.text('A MOMENT TO PAUSE'),
            300,
            scrollable: find
                .byWidgetPredicate((w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down)
                .first,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        for (final (name, id) in [
          ('featured verse', 'f1'),
          ("pastor's encouragement", 'p1'),
        ]) {
          testWidgets('$name ($w)', (tester) async {
            final series = _MockSeries();
            when(() => series.getBibleSeries(
                  limit: any(named: 'limit'),
                  isActive: any(named: 'isActive'),
                )).thenAnswer((_) async => [_series()]);
            final featured = _featured(series);
            await pumpScreen(
              tester,
              BlocProvider(
                create: (_) => FeaturedContentDetailCubit(
                  featuredId: id,
                  featuredContentRepository: featured.repository,
                  scriptureFor: featured.scriptureFor,
                )..load(),
                child: const FeaturedContentPage(),
              ),
              width: width,
            );
            expect(
              find.text(id == 'f1' ? 'Colossians 1:3-8' : 'Matthew 11:28'),
              findsOneWidget,
            );
          });
        }

        for (final scale in [1.0, 2.0]) {
          testWidgets('all bible series ($w, text x$scale)', (tester) async {
            final repo = _MockSeries();
            when(() => repo.getBibleSeries(
                  limit: any(named: 'limit'),
                  isActive: any(named: 'isActive'),
                )).thenAnswer((_) async => [
                  _series(),
                  _series(
                    id: 's2',
                    title: 'Sample Series With A Fairly Long Title',
                    subTitle:
                        'A subtitle long enough to wrap onto a second line '
                        'on a phone',
                  ),
                  _series(id: 's3', subTitle: ''),
                ]);
            await pumpScreen(
              tester,
              BlocProvider(
                create: (_) => AllBibleSeriesCubit(repo)..load(),
                child: const AllBibleSeriesPage(),
              ),
              width: width,
              textScale: scale,
            );
            expect(find.byType(BibleSeriesListCard), findsWidgets);
            // Scroll to the last card; any overflow on the way fails the test.
            await tester.drag(find.byType(ListView), const Offset(0, -2000));
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(find.byType(BibleSeriesListCard), findsWidgets);
          });
        }

        testWidgets('bible series detail ($w)', (tester) async {
          final series = _MockSeries();
          final completions = _MockCompletions();
          when(() => series.getBibleSeriesDetails(bibleSeriesId: 's1'))
              .thenAnswer((_) async => _series());
          when(() => completions.getAllCompletions(bibleSeriesId: 's1'))
              .thenAnswer((_) async => {});
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => BibleSeriesDetailCubit(
                bibleSeriesId: 's1',
                bibleSeriesRepository: series,
                completionsRepository: completions,
                analytics: _NoopAnalytics(),
                events: AppEventBus(),
              )..load(),
              child: const BibleSeriesDetailPage(),
            ),
            width: width,
          );
          expect(find.text('Discussion'), findsOneWidget);
          expect(find.text('READ'), findsWidgets);
        });

        testWidgets('content detail with every body type ($w)', (tester) async {
          final series = _MockSeries();
          final completions = _MockCompletions();
          when(() => series.getContentDetails(
                bibleSeriesId: 's1',
                seriesContentId: 'q',
              )).thenAnswer((_) async => _content());
          when(() => completions.getCompletionOrNull(seriesContentId: 'q'))
              .thenAnswer((_) async => null);
          when(() => series.getBibleSeriesDetails(bibleSeriesId: 's1'))
              .thenAnswer((_) async => _series());
          final passages = FakeBiblePassageRepository()
            ..passages['JHN.3.16-JHN.3.17'] = buildPassage(
              id: 'JHN.3.16-JHN.3.17',
              reference: 'John 3:16-17',
              verses: {
                'JHN.3.16': 'For God so loved the world...',
                'JHN.3.17': 'For God',
              },
              copyright: 'Copyright Biblica',
            )
            ..passages['PSA.23.1'] = buildPassage(
              id: 'PSA.23.1',
              reference: 'Psalm 23:1',
              verses: {'PSA.23.1': 'The Lord is my shepherd'},
              copyright: 'Copyright Biblica',
            );
          await pumpScreen(
            tester,
            MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (_) => ContentDetailCubit(
                    bibleSeriesId: 's1',
                    contentId: 'q',
                    bibleSeriesRepository: series,
                    completionsRepository: completions,
                    analytics: _NoopAnalytics(),
                    events: AppEventBus(),
                    session: AppSession()..update(_user),
                  )..load(),
                ),
                BlocProvider(
                  create: (_) => ScriptureCubit(
                    source: const SeriesDayScripture(
                        seriesId: 's1', contentId: 'q'),
                    bibleSeriesRepository: series,
                    biblePassageRepository: passages,
                    bibleVersionRepository: FakeBibleVersionRepository(),
                    bibleReaderRepository: FakeBibleReaderRepository(),
                    events: AppEventBus(),
                  ),
                ),
              ],
              child: const ContentDetailPage(contentType: 'REFLECT'),
            ),
            width: width,
          );
          expect(find.text('Born again'), findsOneWidget);
          expect(find.text('John 3:16-17'), findsOneWidget);
          expect(find.text('Psalm 23:1'), findsOneWidget);
          expect(find.text('Copyright Biblica'), findsOneWidget);
          expect(find.text('Version'), findsOneWidget); // versions not listed
          final scrollable = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(find.text('What stood out?'), 200,
              scrollable: scrollable);
          expect(find.text('What stood out?'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Upload Photo!'), 200,
              scrollable: scrollable);
          expect(find.text('Upload Photo!'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.byIcon(Icons.check_circle),
            200,
            scrollable: scrollable,
          );
          expect(find.byIcon(Icons.check_circle), findsOneWidget);
        });

        for (final section in [
          CommunitySection.prayer,
          CommunitySection.testimonies,
          CommunitySection.devotionals,
        ]) {
          testWidgets('community ${section.name} ($w)', (tester) async {
            await pumpScreen(
              tester,
              MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) => CommunityCubit(
                      challengeGroupsRepository:
                          FakeChallengeGroupsRepository(),
                      analytics: _NoopAnalytics(),
                      session: AppSession()..update(_user),
                    ),
                  ),
                  ..._postProviders(),
                ],
                child: CommunityPage(section: section),
              ),
              width: width,
            );
            final scrollable = find
                .byWidgetPredicate((w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down)
                .first;
            switch (section) {
              case CommunitySection.prayer:
                await tester.scrollUntilVisible(
                    find.textContaining('(p2)'), 300,
                    scrollable: scrollable);
                expect(find.textContaining('(p1)'), findsOneWidget);
              case CommunitySection.testimonies:
                await tester.scrollUntilVisible(
                    find.text('God provided a job.'), 300,
                    scrollable: scrollable);
              case _:
                await tester.scrollUntilVisible(
                    find.text('Faithfulness in the small things'), 300,
                    scrollable: scrollable);
                expect(find.text('Meeting God in the quiet'), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          });
        }

        testWidgets('devotional ($w)', (tester) async {
          final repository = FakeDevotionalsRepository()
            ..all = [
              buildDevotional(
                'd1',
                body: 'In a world that is always loud, the invitation of Psalm '
                    '46 is to stop striving.\n\nStillness is not doing '
                    'nothing. It is trusting that God is God, and we are not.',
              ),
            ];
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => DevotionalDetailCubit(
                devotionalId: 'd1',
                devotionalsRepository: repository,
              )..load(),
              child: const DevotionalPage(),
            ),
            width: width,
          );
          expect(find.text('Meeting God in the quiet'), findsOneWidget);
          expect(find.text('Maya Roberts'), findsOneWidget);
          expect(find.textContaining('Stillness is not doing'), findsOneWidget);
        });

        testWidgets('forum ($w)', (tester) async {
          final forum = _MockForum();
          final settings = _MockSettings();
          when(() => forum.watchForum('s1'))
              .thenAnswer((_) => const Stream.empty());
          when(() => forum.watchThreads('s1', isAdmin: any(named: 'isAdmin')))
              .thenAnswer((_) => Stream.value([_thread()]));
          when(settings.getNotificationSettings)
              .thenAnswer((_) async => _settings);
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => ForumCubit(
                forumId: 's1',
                forumRepository: forum,
                notificationSettings: settings,
                session: AppSession()..update(_user),
                events: AppEventBus(),
              )..load(),
              child: const ForumPage(),
            ),
            width: width,
          );
          expect(find.text('Forum'), findsOneWidget);
          expect(find.text('What does being born again mean?'), findsOneWidget);
          expect(find.text('2 Comments'), findsOneWidget);
          expect(find.byIcon(Icons.notifications_active), findsOneWidget);
        });

        testWidgets('thread detail ($w)', (tester) async {
          final forum = _MockForum();
          final settings = _MockSettings();
          when(() => forum.watchThread('t1', 's1'))
              .thenAnswer((_) => Stream.value(_thread()));
          when(() => forum.watchComments('t1', 's1')).thenAnswer(
            (_) => Stream.value([_comment('c1'), _comment('c2', parent: 'c1')]),
          );
          when(settings.getNotificationSettings)
              .thenAnswer((_) async => _settings);
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => ThreadCubit(
                forumId: 's1',
                threadId: 't1',
                forumRepository: forum,
                notificationSettings: settings,
                session: AppSession()..update(_user),
                events: AppEventBus(),
              )..load(),
              child: const ThreadDetailPage(focusCommentId: 'c2'),
            ),
            width: width,
          );
          expect(find.text('Comment c1'), findsOneWidget);
          expect(find.text('Comment c2'), findsOneWidget);
          expect(find.text('Hide Replies'), findsOneWidget);
          expect(find.text('Write a comment...'), findsOneWidget);
        });

        testWidgets('profile ($w)', (tester) async {
          final session = AppSession()..update(_user);
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => ProfileCubit(_MockProfile(), session),
              child: const ProfilePage(appVersion: '3.0.1'),
            ),
            width: width,
          );
          expect(find.text('Profile'), findsOneWidget);
          expect(find.text('Ada Lovelace'), findsOneWidget);
          expect(find.text('Version 3.0.1'), findsOneWidget);
          expect(find.text('My Notes & Saved Verses'), findsOneWidget);
        });

        testWidgets('bible notes ($w)', (tester) async {
          final reader = FakeBibleReaderRepository();
          await reader.addSavedVerse(const NewSavedVerse(
            verseIds: ['JHN.3.16'],
            reference: 'John 3:16',
            note:
                'A long note that should wrap onto more than one line on phones',
            origin: SeriesDayOrigin(seriesId: 's1', contentId: 'c1'),
          ));
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => BibleNotesCubit(
                bibleReaderRepository: reader,
                biblePassageRepository: FakeBiblePassageRepository(),
                bibleSeriesRepository: FakeBibleSeriesRepository(),
                bibleVersionRepository: FakeBibleVersionRepository(),
                events: AppEventBus(),
              )..load(),
              child: const BibleNotesPage(),
            ),
            width: width,
          );
          expect(find.text('Notes & Saved Verses'), findsOneWidget);
          expect(find.text('John 3:16'), findsOneWidget);
        });

        testWidgets('notification settings ($w)', (tester) async {
          final settings = _MockSettings();
          when(settings.getNotificationSettings)
              .thenAnswer((_) async => _settings);
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => NotificationSettingsCubit(settings)..load(),
              child: const NotificationSettingsPage(),
            ),
            width: width,
          );
          expect(find.text('Daily Engagement Reminder'), findsOneWidget);
          expect(find.text('Comment Likes'), findsOneWidget);
          expect(find.text('Nudges'), findsOneWidget);
        });

        testWidgets('report a problem ($w)', (tester) async {
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => BugReportCubit(
                repository: FakeBugReportRepository(),
                diagnostics: FakeDiagnosticsCollector(),
              )..load(),
              child: const ReportProblemPage(),
            ),
            width: width,
          );
          expect(find.text('Report a Problem'), findsOneWidget);
          expect(find.text('Something isn’t working'), findsOneWidget);
          expect(find.text('Sent with your report'), findsOneWidget);
        });

        testWidgets('community ($w)', (tester) async {
          final groups = FakeChallengeGroupsRepository();
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => CommunityCubit(
                challengeGroupsRepository: groups,
                analytics: _NoopAnalytics(),
                session: AppSession()..update(_user),
              )..load(),
              child: const CommunityPage(),
            ),
            width: width,
          );
          groups.myGroups.add([
            buildGroup(memberIds: ['u1', 'u2', 'u3', 'u4', 'u5', 'u6']),
            buildGroup(
              id: 'LNG234',
              name: 'A group with a fairly long name that should wrap nicely',
            ),
          ]);
          groups.myInvites.add([
            buildGroup(id: 'INV234', memberIds: ['u2'], invitedIds: ['u1']),
          ]);
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Challenge Groups'), findsOneWidget);
          expect(find.byType(GroupCard), findsNWidgets(2));
          expect(find.byType(InviteCard), findsOneWidget);
          await tester.drag(
              find.byType(ListView).first, const Offset(0, -2000));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Find a group'), findsOneWidget);
        });

        testWidgets('find a group ($w)', (tester) async {
          final groups = FakeChallengeGroupsRepository()
            ..publicGroups[''] = [
              buildGroup(
                id: 'PUB234',
                name: 'A public group with a long name that wraps',
                description: 'We read together every morning before work and '
                    'share one thing that stood out. Everyone is welcome to '
                    'join, wherever you are in the series.',
                isPublic: true,
                memberIds: ['u2', 'u3', 'u4', 'u5', 'u6'],
              ),
            ];
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => FindGroupsCubit(
                challengeGroupsRepository: groups,
                analytics: _NoopAnalytics(),
                session: AppSession()..update(_user),
              )..load(),
              child: const FindGroupsPage(),
            ),
            width: width,
          );
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Find a group'), findsOneWidget);
          expect(find.byType(PublicGroupCard), findsOneWidget);
        });

        testWidgets('challenge group ($w)', (tester) async {
          final groups = FakeChallengeGroupsRepository();
          final achievements = FakeAchievementsRepository();
          final series = FakeBibleSeriesRepository()
            ..hasActive = true
            ..seriesList = [_series()];
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => ChallengeGroupCubit(
                groupId: 'ABC234',
                challengeGroupsRepository: groups,
                achievementsRepository: achievements,
                bibleSeriesRepository: series,
                analytics: _NoopAnalytics(),
                session: AppSession()..update(_user),
              )..load(),
              child: const ChallengeGroupPage(),
            ),
            width: width,
          );
          groups.group.add(
              buildGroup(memberIds: ['u1', 'u2', 'u3'], invitedIds: ['u4']));
          await tester.pump();
          await tester.pump();
          achievements
              .userController('u1')
              .add(const Achievements(seriesProgress: 40));
          achievements
              .userController('u2')
              .add(const Achievements(seriesProgress: 0));
          // u3's progress can't be read: shown as unavailable.
          achievements.userController('u3').addError(Exception('denied'));
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('ABC234'), findsOneWidget);
          expect(find.byType(MemberProgressTile), findsNWidgets(3));
          expect(find.text('Invited'), findsOneWidget);
        });

        testWidgets('invite members ($w)', (tester) async {
          final groups = FakeChallengeGroupsRepository()
            ..storedGroup = buildGroup(memberIds: ['u1', 'u2']);
          final directory = FakeUserDirectoryRepository()
            ..results['ma'] = [
              buildDirectoryUser('u2', firstName: 'Mary'),
              buildDirectoryUser('u7', firstName: 'Mark'),
            ];
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => InviteMembersCubit(
                groupId: 'ABC234',
                challengeGroupsRepository: groups,
                userDirectoryRepository: directory,
                analytics: _NoopAnalytics(),
                debounce: Duration.zero,
              )..load(),
              child: const InviteMembersPage(),
            ),
            width: width,
          );
          await tester.enterText(find.byType(TextField), 'ma');
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.byType(CandidateTile), findsNWidgets(2));
          expect(find.text('Already in the group'), findsOneWidget);
        });

        testWidgets('admin home and queue ($w)', (tester) async {
          await pumpScreen(tester, const AdminHomePage(), width: width);
          expect(find.text('Admin Panel'), findsOneWidget);
          expect(find.text('Testimony Approval'), findsOneWidget);

          final admin = _MockAdmin();
          when(admin.getUnverifiedUsers).thenAnswer((_) async => [_user]);
          await pumpScreen(
            tester,
            BlocProvider(
              create: (_) => UserVerificationCubit(admin)..load(),
              child: AdminQueuePage<LocalUser, UserVerificationCubit>(
                title: 'User Verification',
                itemBuilder: (_, u) => UnverifiedUserTile(user: u),
              ),
            ),
            width: width,
          );
          expect(find.text('ada@example.com'), findsOneWidget);
          expect(find.byTooltip('Approve'), findsOneWidget);
        });
      }
    });
  }
}
