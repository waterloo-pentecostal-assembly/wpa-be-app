import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/featured_content/featured_content_detail_cubit.dart';
import 'package:wpa_app/domain/bible/entities.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/featured_content/featured_content_page.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeFeaturedContentRepository featured;
  late FakeBibleReaderRepository reader;

  setUp(() {
    featured = FakeFeaturedContentRepository()
      ..byId['f1'] = buildFeaturedVerse(
        note: 'For God so loved the world: the heart of the gospel.',
      )
      ..byId['p1'] = buildPastorsEncouragement();
    reader = FakeBibleReaderRepository();
  });

  Future<void> pumpPage(WidgetTester tester, {String featuredId = 'f1'}) async {
    final events = AppEventBus();
    addTearDown(events.dispose);
    final passages = FakeBiblePassageRepository()
      ..passages['JHN.3.16-JHN.3.17'] = buildPassage(
        id: 'JHN.3.16-JHN.3.17',
        reference: 'John 3:16-17',
        verses: {
          'JHN.3.16': 'For God so loved the world',
          'JHN.3.17': 'For God sent not his Son',
        },
      )
      ..passages['MAT.11.28'] = buildPassage(
        id: 'MAT.11.28',
        reference: 'Matthew 11:28',
        verses: {'MAT.11.28': 'Come unto me, all ye that labour'},
      );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => FeaturedContentDetailCubit(
          featuredId: featuredId,
          featuredContentRepository: featured,
          scriptureFor: (c) => ScriptureCubit(
            source: FeaturedContentScripture(featuredContentId: c.id),
            bibleSeriesRepository: FakeBibleSeriesRepository(),
            biblePassageRepository: passages,
            bibleVersionRepository: FakeBibleVersionRepository()
              ..versions = const [
                BibleVersion(
                  id: '78a9f6124f344018-01',
                  name: 'New International Version 2011',
                  abbreviation: 'NIV',
                ),
              ],
            bibleReaderRepository: reader,
            events: events,
          ),
        )..load(),
        child: BlocProvider(
          create: (_) => AppearanceCubit(InMemoryAppearanceSettings()),
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const FeaturedContentPage(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  group('featured verse', () {
    testWidgets('shows the passage in the reader and the full note',
        (tester) async {
      await pumpPage(tester);
      expect(find.text('Featured verse'), findsOneWidget);
      expect(find.text('John 3:16-17'), findsOneWidget);
      expect(find.textContaining('sent not his Son'), findsOneWidget);
      expect(find.text('NIV'), findsOneWidget); // fallback: no series running
      expect(find.text('NOTE'), findsOneWidget);
      expect(
        find.text('For God so loved the world: the heart of the gospel.'),
        findsOneWidget,
      );
    });

    testWidgets('saving selected verses saves them to the featured verse',
        (tester) async {
      await pumpPage(tester);
      await tester.tapOnText(find.textRange.ofSubstring('sent not his Son'));
      await settle(tester);
      expect(find.text('John 3:17'), findsOneWidget); // the action bar

      await tester.tap(find.text('Save'));
      await settle(tester);
      final added = reader.added.single;
      expect(added.verseIds, ['JHN.3.17']);
      expect(
          added.origin, const FeaturedContentOrigin(featuredContentId: 'f1'));
      expect(find.text('Saved John 3:17'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4)); // toast expires
    });
  });

  group("pastor's encouragement", () {
    testWidgets('shows the pastor, the full message and the passage',
        (tester) async {
      await pumpPage(tester, featuredId: 'p1');
      expect(find.text("PASTOR'S ENCOURAGEMENT"), findsOneWidget); // header
      expect(find.text('Rest'), findsOneWidget);
      expect(find.text('Grace Lee'), findsOneWidget);
      expect(
        find.text('You do not have to carry every weight on your own today.'),
        findsOneWidget,
      );
      expect(find.text('Matthew 11:28'), findsOneWidget);
      expect(find.textContaining('Come unto me'), findsOneWidget);
    });

    testWidgets('saving selected verses saves them to the encouragement',
        (tester) async {
      await pumpPage(tester, featuredId: 'p1');
      await tester.tapOnText(find.textRange.ofSubstring('Come unto me'));
      await settle(tester);
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(
        reader.added.single.origin,
        const FeaturedContentOrigin(featuredContentId: 'p1'),
      );
      await tester.pump(const Duration(seconds: 4)); // toast expires
    });
  });

  testWidgets('a missing item shows an error', (tester) async {
    await pumpPage(tester, featuredId: 'gone');
    expect(find.text('This is no longer available'), findsOneWidget);
  });
}

/// Pumps frames without waiting for endless animations (loading dots).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
