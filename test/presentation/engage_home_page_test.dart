import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/community_posts/post_list_cubit.dart';
import 'package:wpa_app/application/devotionals/devotionals_cubit.dart';
import 'package:wpa_app/application/engage/engage_home_cubit.dart';
import 'package:wpa_app/application/featured_content/featured_content_cubit.dart';
import 'package:wpa_app/application/prayer_requests/prayer_requests_cubits.dart';
import 'package:wpa_app/application/testimonies/testimonies_cubits.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/bible/entities.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';
import 'package:wpa_app/domain/prayer_requests/entities.dart';
import 'package:wpa_app/domain/testimonies/entities.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/community_posts/post_copy.dart';
import 'package:wpa_app/presentation/features/engage/engage_home_page.dart';
import 'package:wpa_app/presentation/features/engage/widgets/current_series_card.dart';
import 'package:wpa_app/presentation/features/engage/widgets/featured_content_section.dart';
import 'package:wpa_app/presentation/features/engage/widgets/life_together_section.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';
import '../helpers/feature_flags.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late _MockNavigator navigator;
  late FakeFeaturedContentRepository featured;
  late FakeBibleReaderRepository reader;
  late FakeBiblePassageRepository passages;
  late FakePrayerRequestsRepository prayers;
  late FakeTestimoniesRepository testimonies;
  late FakeDevotionalsRepository devotionals;

  setUp(() {
    prayers = FakePrayerRequestsRepository();
    testimonies = FakeTestimoniesRepository();
    devotionals = FakeDevotionalsRepository();
    navigator = _MockNavigator();
    featured = FakeFeaturedContentRepository();
    reader = FakeBibleReaderRepository();
    passages = FakeBiblePassageRepository()
      ..passages['JHN.3.16-JHN.3.17'] = buildPassage(
        id: 'JHN.3.16-JHN.3.17',
        reference: 'John 3:16-17',
        verses: {
          'JHN.3.16': 'For God so loved the world.',
          'JHN.3.17': 'For God sent not his Son to condemn.',
        },
      )
      ..passages['MAT.11.28'] = buildPassage(
        id: 'MAT.11.28',
        reference: 'Matthew 11:28',
        verses: {'MAT.11.28': 'Come unto me, all ye that labour.'},
      );
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Iterable<Feature> features = Feature.values,
    required DateTime now,
    LocalUser? user,
    // Tall enough to lay out the whole page, so every section can be tapped.
    Size size = const Size(800, 3000),
    FakeBibleSeriesRepository? seriesRepository,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final series = seriesRepository ?? FakeBibleSeriesRepository();
    final events = AppEventBus();
    addTearDown(events.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: navigator,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => featureFlagsCubitFor(enabled: features),
            ),
            BlocProvider(
              create: (_) => EngageHomeCubit(
                bibleSeriesRepository: series,
                achievementsRepository: FakeAchievementsRepository(),
                session: FakeSession(user),
                clock: () => now,
              )..load(),
            ),
            BlocProvider(
              create: (_) => FeaturedContentCubit(
                featuredContentRepository: featured,
                scriptureFor: (FeaturedContent c) => ScriptureCubit(
                  source: FeaturedContentScripture(featuredContentId: c.id),
                  bibleSeriesRepository: series,
                  biblePassageRepository: passages,
                  bibleVersionRepository: FakeBibleVersionRepository(),
                  bibleReaderRepository: reader,
                  events: events,
                ),
              )..load(),
            ),
            BlocProvider<AllPostsCubit<PrayerRequest>>(
              create: (_) => AllPrayerRequestsCubit(
                actions: PrayerRequestActions(
                  repository: prayers,
                  analytics: FakeAnalytics(),
                  events: events,
                ),
                events: events,
                pageSize: kHomePreviewCount,
              )..load(),
            ),
            BlocProvider<AllPostsCubit<Testimony>>(
              create: (_) => AllTestimoniesCubit(
                actions: TestimonyActions(
                  repository: testimonies,
                  analytics: FakeAnalytics(),
                  events: events,
                ),
                events: events,
                pageSize: kHomePreviewCount,
              )..load(),
            ),
            BlocProvider(
              create: (_) => DevotionalsCubit(
                devotionalsRepository: devotionals,
                pageSize: kHomePreviewCount,
              )..load(),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const EngageHomePage(fallbackGiveUrl: ''),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // Gated sections build (and start loading) once the flags are read.
    await tester.pump();
  }

  testWidgets('says good morning before noon', (tester) async {
    await pumpHome(
      tester,
      now: DateTime(2026, 3, 1, 9),
      user: buildUser(firstName: 'Grace'),
    );
    expect(find.text('Good morning, Grace!'), findsOneWidget);
  });

  testWidgets('says good evening from noon', (tester) async {
    await pumpHome(
      tester,
      now: DateTime(2026, 3, 1, 19),
      user: buildUser(firstName: 'Grace'),
    );
    expect(find.text('Good evening, Grace!'), findsOneWidget);
  });

  testWidgets('leaves out an empty name', (tester) async {
    await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
    expect(find.text('Good morning!'), findsOneWidget);
  });

  testWidgets('shows the give card instead of media', (tester) async {
    await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
    await tester.scrollUntilVisible(
      find.text('Give'),
      200,
      scrollable: find
          .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
          .first,
    );
    expect(find.text('Support the ministry with a gift.'), findsOneWidget);
    expect(find.text('Media'), findsNothing);
  });

  testWidgets(
      'without an active series: life together, devotionals, featured, past '
      'series, then give', (tester) async {
    featured.current = [buildFeaturedVerse()];
    devotionals.all = [buildDevotional('d1')];
    await pumpHome(
      tester,
      now: DateTime(2026, 3, 1, 9),
      size: const Size(390, 4000),
    );

    final tops = [
      for (final title in [
        'Pray & celebrate',
        'Prayer Requests',
        'Testimonies',
        'Community devotionals',
        'Featured verse',
        'Past Bible Series',
        'Give',
      ])
        tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
  });

  /// What the home carousels show, not the invisible copies that set their
  /// height.
  Finder shown(Finder finder) => find.descendant(
        of: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.right),
        matching: finder,
      );

  group('with an active series', () {
    FakeBibleSeriesRepository activeSeries() => FakeBibleSeriesRepository()
      ..hasActive = true
      ..seriesList = [
        buildSeries(days: [
          for (var d = 0; d < 7; d++) DateTime(2026, 2, 26 + d),
        ]),
      ];

    testWidgets('phones: the series card first, then life together',
        (tester) async {
      await pumpHome(
        tester,
        now: DateTime(2026, 3, 1, 9),
        size: const Size(390, 3000),
        seriesRepository: activeSeries(),
      );

      final seriesCard = tester.getRect(find.byType(CurrentSeriesSection));
      final lifeTogether = tester.getRect(find.byType(LifeTogetherSection));
      expect(lifeTogether.top, seriesCard.bottom + AppSpacing.xxl);
      expect(lifeTogether.width, seriesCard.width);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'tablets: life together beside the series card, the card as tall',
        (tester) async {
      // Long enough that life together is taller than the card's minimum.
      final long = 'Please pray for my family this week. ' * 10;
      prayers.all = [buildPrayerRequest('p1', request: long)];
      testimonies.all = [buildTestimony('t1', request: long)];
      devotionals.all = [buildDevotional('d1')];
      await pumpHome(
        tester,
        now: DateTime(2026, 3, 1, 9),
        size: const Size(1100, 3000),
        seriesRepository: activeSeries(),
      );

      final seriesCard = tester.getRect(find.byType(CurrentSeriesCard));
      final lifeTogether = tester.getRect(find.byType(LifeTogetherSection));
      expect(lifeTogether.left, greaterThan(seriesCard.right));
      expect(lifeTogether.top, seriesCard.top);
      expect(seriesCard.width, greaterThan(lifeTogether.width));
      // Taller than its own minimum, to line up with life together.
      expect(seriesCard.height, greaterThan(520));
      expect(seriesCard.height, moreOrLessEquals(lifeTogether.height));
      // The rest across the full width, below both.
      final devotionalsTop =
          tester.getTopLeft(find.text('Community devotionals')).dy;
      expect(devotionalsTop, greaterThan(seriesCard.bottom));
      expect(tester.takeException(), isNull);
    });
  });

  group('life together', () {
    // Wide enough for three cards side by side.
    const wide = Size(1200, 3000);

    testWidgets(
        'the newest three prayer requests and testimonies, with Pray / Amen '
        'and View all', (tester) async {
      prayers.all = [
        for (var i = 1; i <= 4; i++)
          buildPrayerRequest('p$i', request: 'Prayer $i'),
      ];
      testimonies.all = [buildTestimony('t1', request: 'God provided.')];
      final semantics = tester.ensureSemantics();
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9), size: wide);

      expect(find.text('Pray & celebrate'), findsOneWidget);
      for (var i = 1; i <= 3; i++) {
        expect(shown(find.text('Prayer $i')), findsOneWidget);
      }
      expect(shown(find.text('Prayer 4')), findsNothing);
      expect(shown(find.text('PRAY')), findsNWidgets(3));
      expect(shown(find.text('God provided.')), findsOneWidget);
      expect(shown(find.text('AMEN')), findsOneWidget);
      expect(find.text('VIEW MY'), findsNothing);
      expect(find.byTooltip('Share a request'), findsOneWidget);
      expect(find.byTooltip('Share a testimony'), findsOneWidget);

      await tester.tap(shown(find.text('PRAY')).at(1));
      await tester.pump();
      expect(prayers.prayedIds, ['p2']);
      expect(shown(find.text('PRAYED!')), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('View all prayer requests'));
      verify(() => navigator.openPrayerRequests()).called(1);
      await tester.tap(find.bySemanticsLabel('View all testimonies'));
      verify(() => navigator.openTestimonies()).called(1);
      // A card opens the rest of it in the Community tab.
      await tester.tap(shown(find.text('Prayer 3')));
      verify(() => navigator.openPrayerRequests()).called(1);
      semantics.dispose();
    });

    testWidgets('a long request is cut short', (tester) async {
      final long = 'Please pray for my family. ' * 20;
      prayers.all = [buildPrayerRequest('p1', request: long)];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9), size: wide);

      final text = tester.widget<Text>(shown(find.text(long)));
      expect(text.maxLines, kHomePostMaxLines);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('with nothing shared yet, says so and offers to share',
        (tester) async {
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9), size: wide);

      expect(find.text(PostCopy.prayerRequests.emptyAll), findsOneWidget);
      expect(find.text(PostCopy.testimonies.emptyAll), findsOneWidget);
      expect(find.text('Share a request'), findsOneWidget);
      expect(find.text('Share a testimony'), findsOneWidget);
      expect(find.text('PRAY'), findsNothing);
    });

    testWidgets('a failed load can be retried', (tester) async {
      prayers.failOn('getPrayerRequests');
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9), size: wide);
      expect(find.text('Fake failure'), findsNothing);
      expect(find.text(PostCopy.prayerRequests.loadError), findsOneWidget);

      prayers
        ..succeedOn('getPrayerRequests')
        ..all = [buildPrayerRequest('p1', request: 'Back again')];
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(shown(find.text('Back again')), findsOneWidget);
    });

    testWidgets('on phones the next card peeks in and swipes over',
        (tester) async {
      prayers.all = [
        buildPrayerRequest('p1', request: 'First'),
        buildPrayerRequest('p2', request: 'Second'),
      ];
      await pumpHome(
        tester,
        now: DateTime(2026, 3, 1, 9),
        size: const Size(390, 3000),
      );
      final second = shown(find.text('Second'));
      expect(tester.getRect(second).left, greaterThan(390 - 60));
      expect(tester.getRect(second).left, lessThan(390));

      await tester.drag(shown(find.text('First')), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(second).left, lessThan(100));
    });
  });

  group('community devotionals', () {
    testWidgets('the newest three as cards, with View all', (tester) async {
      devotionals.all = [
        buildDevotional('d1', body: 'Stillness is not an empty pause.'),
        buildDevotional(
          'd2',
          title: 'Faithfulness in the small things',
          reference: 'Luke 16:10',
          author: null,
        ),
        buildDevotional('d3', title: 'Rest for the weary'),
        buildDevotional('d4', title: 'Fourth'),
      ];
      final semantics = tester.ensureSemantics();
      await pumpHome(
        tester,
        now: DateTime(2026, 3, 1, 9),
        size: const Size(1200, 3000),
      );

      expect(find.text('FROM YOUR CHURCH FAMILY'), findsOneWidget);
      expect(find.text('Community devotionals'), findsOneWidget);
      expect(shown(find.text('Meeting God in the quiet')), findsOneWidget);
      expect(
          shown(find.text('Faithfulness in the small things')), findsOneWidget);
      expect(shown(find.text('Rest for the weary')), findsOneWidget);
      expect(shown(find.text('Fourth')), findsNothing);
      expect(shown(find.text('COMMUNITY DEVOTIONAL')), findsNWidgets(3));
      expect(shown(find.text('Maya Roberts')), findsNWidgets(2));
      expect(shown(find.text('LUKE 16:10')), findsOneWidget);
      expect(
          shown(find.text('Stillness is not an empty pause.')), findsOneWidget);
      expect(shown(find.text('Read & reflect')), findsNWidgets(3));

      await tester.tap(shown(find.text('Faithfulness in the small things')));
      verify(() => navigator.openDevotional('d2')).called(1);
      await tester.tap(find.bySemanticsLabel('View all devotionals'));
      verify(navigator.openDevotionals).called(1);
      semantics.dispose();
    });

    testWidgets('is left out, and not read, without the feature',
        (tester) async {
      devotionals.all = [buildDevotional('d1')];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9), features: const []);
      expect(find.text('Community devotionals'), findsNothing);
      expect(devotionals.callCount('getDevotionals'), 0);
    });

    testWidgets('is left out when there are none, or they fail to load',
        (tester) async {
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
      expect(find.text('Community devotionals'), findsNothing);

      devotionals.failOn('getDevotionals');
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
      expect(find.text('Community devotionals'), findsNothing);
      expect(find.text('Fake failure'), findsNothing);
    });
  });

  group('featured', () {
    testWidgets('is hidden when nothing is featured', (tester) async {
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
      expect(find.text('A MOMENT TO PAUSE'), findsNothing);
    });

    testWidgets('shows the verse, a snippet of the note and the reference',
        (tester) async {
      featured.current = [buildFeaturedVerse()];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));

      expect(find.text('Featured verse'), findsOneWidget);
      expect(
        find.text('For God so loved the world. '
            'For God sent not his Son to condemn.'),
        findsOneWidget,
      );
      expect(find.text('God so loved the world.'), findsOneWidget);
      expect(find.text('JOHN 3:16-17'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('Save saves the whole passage; tapping again removes it',
        (tester) async {
      featured.current = [buildFeaturedVerse()];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));

      await tester.tap(find.text('Save'));
      await tester.pump();
      final added = reader.added.single;
      expect(added.verseIds, ['JHN.3.16', 'JHN.3.17']);
      expect(added.reference, 'John 3:16-17');
      expect(
          added.origin, const FeaturedContentOrigin(featuredContentId: 'f1'));
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Saved John 3:16-17'), findsOneWidget); // toast

      await tester.tap(find.text('Saved'));
      await tester.pump();
      expect(reader.savedVerses, isEmpty);
      expect(find.text('Save'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('shows as saved when it was saved before', (tester) async {
      featured.current = [buildFeaturedVerse()];
      reader.savedVerses.add(SavedVerse(
        id: 's1',
        verseIds: const ['JHN.3.16', 'JHN.3.17'],
        reference: 'John 3:16-17',
        origin: const FeaturedContentOrigin(featuredContentId: 'f1'),
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ));
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('opens the featured verse screen', (tester) async {
      featured.current = [buildFeaturedVerse()];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));
      await tester.tap(find.text('JOHN 3:16-17'));
      verify(() => navigator.openFeaturedContent('f1')).called(1);
    });

    testWidgets("a pastor's encouragement shows the pastor, title and message",
        (tester) async {
      featured.current = [buildPastorsEncouragement()];
      await pumpHome(tester, now: DateTime(2026, 3, 1, 9));

      expect(find.text("Pastor's encouragement"), findsOneWidget); // section
      expect(find.text("PASTOR'S ENCOURAGEMENT"), findsOneWidget); // card
      expect(find.text('Grace Lee'), findsOneWidget);
      expect(find.text('Rest'), findsOneWidget);
      expect(
        find.text('You do not have to carry every weight on your own today.'),
        findsOneWidget,
      );
      expect(find.text('MATTHEW 11:28'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(reader.added.single.verseIds, ['MAT.11.28']);
      expect(
        reader.added.single.origin,
        const FeaturedContentOrigin(featuredContentId: 'p1'),
      );

      await tester.tap(find.text('Rest'));
      verify(() => navigator.openFeaturedContent('p1')).called(1);
      await tester.pumpAndSettle(const Duration(seconds: 5)); // toast
    });

    group('several items', () {
      setUp(() {
        featured.current = [
          buildPastorsEncouragement(),
          buildFeaturedVerse(),
          buildFeaturedVerse(id: 'f2', note: 'Another note.'),
        ];
      });

      final dots = find.descendant(
        of: find.descendant(
          of: find.byType(FeaturedContentSection),
          matching: find
              .byWidgetPredicate((w) => w.runtimeType.toString() == '_Dots'),
        ),
        matching: find.byType(AnimatedContainer),
      );

      /// The widest dot.
      int currentDot(WidgetTester tester) {
        final widths = [
          for (var i = 0; i < dots.evaluate().length; i++)
            tester.getSize(dots.at(i)).width,
        ];
        return widths.indexOf(widths.reduce((a, b) => a > b ? a : b));
      }

      /// [finder] in the cards shown (not the invisible copies sizing them).
      Finder shown(Finder finder) => find.descendant(
            of: find.byWidgetPredicate(
              (w) => w is ListView && w.scrollDirection == Axis.horizontal,
            ),
            matching: finder,
          );

      testWidgets('are a carousel the user swipes through, with dots',
          (tester) async {
        await pumpHome(
          tester,
          now: DateTime(2026, 3, 1, 9),
          size: const Size(390, 3000),
        );
        expect(find.text('Featured'), findsOneWidget);
        expect(dots, findsNWidgets(3));
        expect(currentDot(tester), 0);

        final rest = shown(find.text('Rest'));
        final verse = shown(find.text('JOHN 3:16-17')).first;
        final restX = tester.getTopLeft(rest).dx;
        expect(tester.getTopLeft(verse).dx, greaterThan(300)); // peeking

        await tester.fling(rest, const Offset(-200, 0), 1000);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        // The verse settled where the encouragement was.
        expect(tester.getTopLeft(verse).dx, closeTo(restX, 1));
        expect(currentDot(tester), 1);

        await tester.tap(verse);
        verify(() => navigator.openFeaturedContent('f1')).called(1);
      });

      testWidgets('cards are as tall as the tallest', (tester) async {
        await pumpHome(
          tester,
          now: DateTime(2026, 3, 1, 9),
          size: const Size(390, 3000),
        );
        // The encouragement and the first verse (the third is off screen).
        final cards = shown(find.byWidgetPredicate((w) =>
            w is AppCard &&
            (w.color == AppPalette.light.amberPale ||
                w.color == AppPalette.light.sagePale)));
        expect(cards, findsNWidgets(2));
        expect(
          tester.getSize(cards.at(0)).height,
          tester.getSize(cards.at(1)).height,
        );
      });

      testWidgets('on tablets two cards show side by side', (tester) async {
        await pumpHome(
          tester,
          now: DateTime(2026, 3, 1, 9),
          size: const Size(1024, 3000),
        );
        final rest = tester.getTopLeft(shown(find.text('Rest')));
        final verse = tester.getTopLeft(shown(find.text('JOHN 3:16-17')).first);
        expect(verse.dx, greaterThan(rest.dx));
        expect(verse.dx, lessThan(1024));
        // Three cards, two at a time: two positions.
        expect(dots, findsNWidgets(2));
      });
    });
  });
}
