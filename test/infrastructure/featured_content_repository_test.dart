import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';
import 'package:wpa_app/domain/featured_content/exceptions.dart';
import 'package:wpa_app/domain/user_profile/entities.dart';
import 'package:wpa_app/infrastructure/featured_content/featured_content_repository.dart';

import '_support/fakes.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FeaturedContentRepository repository;
  final now = DateTime(2026, 11, 25, 9);

  CollectionReference<Map<String, dynamic>> featured() =>
      firestore.collection('featured_content');

  Map<String, dynamic> verseDoc({
    String passageId = 'COL.1.3-COL.1.8',
    String reference = 'Colossians 1:3-8',
    String? note = 'Thanksgiving',
    required DateTime start,
    required DateTime? end,
    String type = 'verse',
  }) =>
      {
        'type': type,
        'passage_id': passageId,
        'reference': reference,
        if (note != null) 'note': note,
        'start_date': Timestamp.fromDate(start),
        if (end != null) 'end_date': Timestamp.fromDate(end),
        'created_by': 'admin',
      };

  Map<String, dynamic> encouragementDoc({
    String title = 'Rest',
    String body = 'You do not have to carry every weight on your own today.',
    String? authorUid = 'pastor1',
    DateTime? start,
    DateTime? end,
  }) =>
      {
        'type': 'pastors_encouragement',
        'passage_id': 'MAT.11.28',
        'reference': 'Matthew 11:28',
        'title': title,
        'body': body,
        if (authorUid != null) 'author_uid': authorUid,
        'start_date': Timestamp.fromDate(start ?? DateTime(2026, 11, 23)),
        'end_date': Timestamp.fromDate(end ?? DateTime(2026, 12, 1, 23, 59)),
        'created_by': 'admin',
      };

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = FeaturedContentRepository(
      firestore,
      createStorageMock(),
      clock: () => now,
    );
    await firestore.collection('users').doc('pastor1').set({
      'first_name': 'Grace',
      'last_name': 'Lee',
      'thumbnail': 'gs://bucket/users/pastor1/thumb.jpg',
    });
  });

  group('getCurrentContent', () {
    test('is empty when nothing is featured', () async {
      expect(await repository.getCurrentContent(), isEmpty);
    });

    test('is everything whose dates include now, latest start first', () async {
      await featured().doc('past').set(verseDoc(
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 11, 8),
          ));
      await featured().doc('future').set(verseDoc(
            start: DateTime(2026, 12, 1),
            end: DateTime(2026, 12, 8),
          ));
      await featured().doc('older').set(verseDoc(
            start: DateTime(2026, 11, 20),
            end: DateTime(2026, 11, 30),
          ));
      await featured().doc('encouragement').set(encouragementDoc(
            start: DateTime(2026, 11, 23),
          ));
      await featured().doc('newest').set(verseDoc(
            passageId: 'JHN.3.16',
            reference: 'John 3:16',
            start: DateTime(2026, 11, 24),
            end: DateTime(2026, 11, 30, 23, 59, 59),
          ));
      await featured().doc('other-type').set(verseDoc(
            type: 'announcement',
            start: DateTime(2026, 11, 24),
            end: DateTime(2026, 11, 30),
          ));

      final items = await repository.getCurrentContent();
      expect(items.map((i) => i.id), ['newest', 'encouragement', 'older']);
      final verse = items.first as FeaturedVerse;
      expect(verse.passageId, 'JHN.3.16');
      expect(verse.reference, 'John 3:16');
      expect(verse.note, 'Thanksgiving');
      expect(verse.startDate, DateTime(2026, 11, 24));
      expect(verse.endDate, DateTime(2026, 11, 30, 23, 59, 59));
    });

    test("reads a pastor's encouragement and its pastor", () async {
      await featured().doc('e1').set(encouragementDoc());
      final item =
          (await repository.getCurrentContent()).single as PastorsEncouragement;
      expect(item.id, 'e1');
      expect(item.passageId, 'MAT.11.28');
      expect(item.reference, 'Matthew 11:28');
      expect(item.title, 'Rest');
      expect(item.body,
          'You do not have to carry every weight on your own today.');
      expect(item.authorId, 'pastor1');
      expect(
        item.author,
        UserSnippet(
          firstName: 'Grace',
          lastName: 'Lee',
          thumbnail: 'gs://bucket/users/pastor1/thumb.jpg',
          thumbnailUrl: downloadUrlFor('gs://bucket/users/pastor1/thumb.jpg'),
        ),
      );
    });

    test('an unknown or missing pastor leaves the author out', () async {
      await featured().doc('nobody').set(encouragementDoc(authorUid: null));
      await featured().doc('unknown').set(
          encouragementDoc(authorUid: 'gone', start: DateTime(2026, 11, 24)));
      final items = await repository.getCurrentContent();
      expect(items, hasLength(2));
      for (final item in items.cast<PastorsEncouragement>()) {
        expect(item.author, isNull);
      }
      expect(items.cast<PastorsEncouragement>().first.authorId, 'gone');
    });

    test('content without an end date is never featured', () async {
      await featured()
          .doc('open')
          .set(verseDoc(start: DateTime(2026, 1, 1), end: null));
      expect(await repository.getCurrentContent(), isEmpty);
    });

    test("a verse's missing note reads as none", () async {
      await featured().doc('quiet').set(verseDoc(
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 12, 1),
            note: null,
          ));
      final verse = (await repository.getCurrentContent()).single;
      expect((verse as FeaturedVerse).note, '');
    });

    test('skips malformed documents', () async {
      await featured().doc('no-passage').set({
        'type': 'verse',
        'start_date': Timestamp.fromDate(DateTime(2026, 11, 24)),
        'end_date': Timestamp.fromDate(DateTime(2026, 11, 30)),
      });
      await featured().doc('no-title').set(encouragementDoc(title: ' '));
      await featured().doc('no-body').set(encouragementDoc(body: ''));
      await featured().doc('good').set(verseDoc(
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 12, 1),
          ));
      final items = await repository.getCurrentContent();
      expect(items.map((i) => i.id), ['good']);
    });
  });

  group('getContent', () {
    test('reads a verse or an encouragement by id, featured now or not',
        () async {
      await featured().doc('f1').set(verseDoc(
            start: DateTime(2026, 1, 1),
            end: DateTime(2026, 1, 8),
          ));
      await featured().doc('e1').set(encouragementDoc(
            start: DateTime(2026, 1, 1),
            end: DateTime(2026, 1, 8),
          ));
      final verse = await repository.getContent('f1');
      expect(verse, isA<FeaturedVerse>());
      expect(verse.reference, 'Colossians 1:3-8');
      final encouragement = await repository.getContent('e1');
      expect(encouragement, isA<PastorsEncouragement>());
      expect((encouragement as PastorsEncouragement).author!.fullName,
          'Grace Lee');
    });

    test('a missing document or another type is not found', () async {
      await featured().doc('other').set(verseDoc(
            type: 'announcement',
            start: DateTime(2026, 1, 1),
            end: DateTime(2026, 1, 8),
          ));
      for (final id in ['missing', 'other']) {
        await expectLater(
          repository.getContent(id),
          throwsA(isA<FeaturedContentException>().having(
            (e) => e.code,
            'code',
            FeaturedContentExceptionCode.notFound,
          )),
        );
      }
    });
  });
}
