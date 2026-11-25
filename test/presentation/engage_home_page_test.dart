import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/engage/engage_home_cubit.dart';
import 'package:wpa_app/application/featured_content/featured_content_cubit.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/bible/entities.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/engage/engage_home_page.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late _MockNavigator navigator;
  late FakeFeaturedContentRepository featured;
  late FakeBibleReaderRepository reader;
  late FakeBiblePassageRepository passages;

  setUp(() {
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
    required DateTime now,
    LocalUser? user,
    // Tall enough to lay out the whole page, so every section can be tapped.
    Size size = const Size(800, 3000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final series = FakeBibleSeriesRepository();
    final events = AppEventBus();
    addTearDown(events.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: navigator,
        child: MultiBlocProvider(
          providers: [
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
    await tester.scrollUntilVisible(find.text('Give'), 200);
    expect(find.text('Support the ministry with a gift.'), findsOneWidget);
    expect(find.text('Media'), findsNothing);
  });

  testWidgets(
      'without an active series: pray & celebrate, featured, past series, '
      'then give', (tester) async {
    featured.current = [buildFeaturedVerse()];
    await pumpHome(
      tester,
      now: DateTime(2026, 3, 1, 9),
      size: const Size(390, 4000),
    );

    final tops = [
      for (final title in [
        'Pray & celebrate',
        'Featured verse',
        'Past Bible Series',
        'Give',
      ])
        tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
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
        of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Dots'),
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
            (w.color == AppColors.amberPale || w.color == AppColors.sagePale)));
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
