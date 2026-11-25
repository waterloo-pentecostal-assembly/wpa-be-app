import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/application/featured_content/featured_content_cubit.dart';
import 'package:wpa_app/application/featured_content/featured_content_detail_cubit.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeFeaturedContentRepository featured;
  late FakeBiblePassageRepository passages;
  late AppEventBus events;
  late List<FeaturedContent> readers;

  setUp(() {
    featured = FakeFeaturedContentRepository();
    passages = FakeBiblePassageRepository()
      ..passages['JHN.3.16-JHN.3.17'] = buildPassage(
        id: 'JHN.3.16-JHN.3.17',
        reference: 'John 3:16-17',
        verses: {'JHN.3.16': 'For God so loved', 'JHN.3.17': 'For God sent'},
      )
      ..passages['MAT.11.28'] = buildPassage(
        id: 'MAT.11.28',
        reference: 'Matthew 11:28',
        verses: {'MAT.11.28': 'Come unto me'},
      )
      ..passages['PSA.23.1'] = buildPassage(
        id: 'PSA.23.1',
        reference: 'Psalms 23:1',
        verses: {'PSA.23.1': 'The Lord is my shepherd'},
      );
    events = AppEventBus();
    readers = [];
  });

  tearDown(() => events.dispose());

  ScriptureCubit newScripture(FeaturedContent item) {
    readers.add(item);
    return ScriptureCubit(
      source: FeaturedContentScripture(featuredContentId: item.id),
      bibleSeriesRepository: FakeBibleSeriesRepository(),
      biblePassageRepository: passages,
      bibleVersionRepository: FakeBibleVersionRepository(),
      bibleReaderRepository: FakeBibleReaderRepository(),
      events: events,
    );
  }

  group('FeaturedContentCubit (home)', () {
    FeaturedContentCubit build() => FeaturedContentCubit(
          featuredContentRepository: featured,
          scriptureFor: newScripture,
        );

    test('nothing featured: no items and no readers', () async {
      final cubit = build();
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.items, isEmpty);
      expect(readers, isEmpty);
      expect(featured.callCount('getCurrentContent'), 1);
      await cubit.close();
    });

    test('every featured item gets a reader of its passage', () async {
      final verse = buildFeaturedVerse();
      final encouragement = buildPastorsEncouragement();
      featured.current = [encouragement, verse];
      final cubit = build();
      await cubit.load();
      await pumpEventQueue();

      expect(cubit.state.items, [encouragement, verse]);
      final first = cubit.scriptureFor(encouragement)!;
      final second = cubit.scriptureFor(verse)!;
      expect(first.source,
          const FeaturedContentScripture(featuredContentId: 'p1'));
      expect(first.state.passages['MAT.11.28']!.status, LoadStatus.success);
      expect(second.state.passageIds, ['JHN.3.16-JHN.3.17']);

      await cubit.close();
      expect(first.isClosed, isTrue);
      expect(second.isClosed, isTrue);
    });

    test('a refresh keeps the readers of unchanged items and replaces the rest',
        () async {
      final verse = buildFeaturedVerse();
      final encouragement = buildPastorsEncouragement();
      featured.current = [encouragement, verse];
      final cubit = build();
      await cubit.load();
      final verseReader = cubit.scriptureFor(verse)!;
      final encouragementReader = cubit.scriptureFor(encouragement)!;

      // The encouragement ended; the verse now has another passage; a new
      // verse is featured.
      final moved = buildFeaturedVerse(passageId: 'PSA.23.1');
      final added = buildFeaturedVerse(id: 'f2');
      featured.current = [added, moved];
      await cubit.load();
      await pumpEventQueue(); // closing finishes asynchronously

      expect(cubit.state.items, [added, moved]);
      expect(encouragementReader.isClosed, isTrue);
      expect(verseReader.isClosed, isTrue);
      expect(cubit.scriptureFor(moved)!.state.passageIds, ['PSA.23.1']);
      expect(readers, hasLength(4));

      // Unchanged: same readers.
      final kept = cubit.scriptureFor(added);
      await cubit.load();
      expect(cubit.scriptureFor(added), same(kept));
      expect(readers, hasLength(4));
      await cubit.close();
    });

    test('a failed refresh keeps the items shown', () async {
      featured.current = [buildFeaturedVerse()];
      final cubit = build();
      await cubit.load();

      featured.failOn('getCurrentContent');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.errorMessage, isNotNull);
      expect(cubit.state.items, hasLength(1));
      expect(cubit.scriptureFor(cubit.state.items.single), isNotNull);
      await cubit.close();
    });
  });

  group('FeaturedContentDetailCubit (screen)', () {
    FeaturedContentDetailCubit build(String id) => FeaturedContentDetailCubit(
          featuredId: id,
          featuredContentRepository: featured,
          scriptureFor: newScripture,
        );

    test('loads the item by id, featured now or not', () async {
      featured.byId['old'] = buildPastorsEncouragement(id: 'old');
      final cubit = build('old');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.content!.id, 'old');
      expect(featured.callCount('getCurrentContent'), 0);
      final scripture = cubit.scripture!;
      expect(scripture.state.passageIds, ['MAT.11.28']);

      // A retry keeps the reader.
      await cubit.load();
      expect(cubit.scripture, same(scripture));
      await cubit.close();
      expect(scripture.isClosed, isTrue);
    });

    test('a missing item shows its message', () async {
      final cubit = build('gone');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.errorMessage, 'This is no longer available');
      expect(cubit.scripture, isNull);
      await cubit.close();
    });
  });
}
