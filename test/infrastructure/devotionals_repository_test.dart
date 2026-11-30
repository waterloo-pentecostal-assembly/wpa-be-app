import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/devotionals/exceptions.dart';
import 'package:wpa_app/domain/user_profile/entities.dart';
import 'package:wpa_app/infrastructure/devotionals/devotionals_repository.dart';

import '_support/fakes.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late DevotionalsRepository repository;
  final now = DateTime(2026, 11, 25, 9);

  CollectionReference<Map<String, dynamic>> devotionals() =>
      firestore.collection('devotionals');

  Map<String, dynamic> doc({
    String title = 'Meeting God in the quiet',
    String body = 'Be still, and know.',
    String? reference = 'Psalm 46:10',
    String? authorUid = 'maya',
    bool approved = true,
    DateTime? publishedAt,
  }) =>
      {
        'title': title,
        'body': body,
        if (reference != null) 'reference': reference,
        if (authorUid != null) 'author_uid': authorUid,
        'is_approved': approved,
        'published_at':
            Timestamp.fromDate(publishedAt ?? DateTime(2026, 11, 20)),
        'created_at': Timestamp.fromDate(DateTime(2026, 11, 18)),
      };

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = DevotionalsRepository(
      firestore,
      createStorageMock(),
      clock: () => now,
    );
    await firestore.collection('users').doc('maya').set({
      'first_name': 'Maya',
      'last_name': 'Roberts',
      'thumbnail': 'gs://bucket/users/maya/thumb.jpg',
    });
  });

  group('getDevotionals', () {
    test('is empty when none are published', () async {
      final page = await repository.getDevotionals(limit: 10);
      expect(page.items, isEmpty);
      expect(page.isEnd, isTrue);
    });

    test('is the approved ones published by now, newest first', () async {
      await devotionals()
          .doc('old')
          .set(doc(title: 'Old', publishedAt: DateTime(2026, 11, 1)));
      await devotionals()
          .doc('new')
          .set(doc(title: 'New', publishedAt: DateTime(2026, 11, 24)));
      await devotionals().doc('pending').set(doc(approved: false));
      await devotionals()
          .doc('scheduled')
          .set(doc(publishedAt: DateTime(2026, 11, 26)));

      final page = await repository.getDevotionals(limit: 10);

      expect(page.items.map((d) => d.id), ['new', 'old']);
    });

    test('reads every field, with the writer from their user document',
        () async {
      await devotionals().doc('d1').set(doc(
            title: '  Meeting God in the quiet ',
            body: 'Be still.\n\nAnd know.',
          ));

      final d = (await repository.getDevotionals(limit: 10)).items.single;

      expect(d.id, 'd1');
      expect(d.title, 'Meeting God in the quiet');
      expect(d.body, 'Be still.\n\nAnd know.');
      expect(d.reference, 'Psalm 46:10');
      expect(d.publishedAt, DateTime(2026, 11, 20));
      expect(d.authorId, 'maya');
      expect(
        d.author,
        UserSnippet(
          firstName: 'Maya',
          lastName: 'Roberts',
          thumbnailUrl: downloadUrlFor('gs://bucket/users/maya/thumb.jpg'),
          thumbnail: 'gs://bucket/users/maya/thumb.jpg',
        ),
      );
    });

    test('the reference and writer are optional', () async {
      await devotionals()
          .doc('anon')
          .set(doc(reference: null, authorUid: null));
      await devotionals()
          .doc('gone')
          .set(doc(authorUid: 'gone', publishedAt: DateTime(2026, 11, 19)));

      final items = (await repository.getDevotionals(limit: 10)).items;

      expect(items.first.reference, '');
      expect(items.first.authorId, isNull);
      expect(items.first.author, isNull);
      expect(items.last.authorId, 'gone');
      expect(items.last.author, isNull);
    });

    test('skips devotionals without a title or body', () async {
      await devotionals().doc('ok').set(doc());
      await devotionals().doc('untitled').set(doc(title: '  '));
      await devotionals().doc('empty').set(doc(body: ''));

      final items = (await repository.getDevotionals(limit: 10)).items;

      expect(items.map((d) => d.id), ['ok']);
    });

    test('pages with a cursor', () async {
      for (var day = 1; day <= 3; day++) {
        await devotionals()
            .doc('d$day')
            .set(doc(publishedAt: DateTime(2026, 11, day)));
      }

      final first = await repository.getDevotionals(limit: 2);
      expect(first.items.map((d) => d.id), ['d3', 'd2']);
      expect(first.isEnd, isFalse);

      final second =
          await repository.getDevotionals(limit: 2, after: first.nextCursor);
      expect(second.items.map((d) => d.id), ['d1']);
      expect(second.isEnd, isTrue);
    });
  });

  group('getDevotional', () {
    test('reads an approved devotional', () async {
      await devotionals().doc('d1').set(doc());
      final d = await repository.getDevotional('d1');
      expect(d.title, 'Meeting God in the quiet');
      expect(d.author!.fullName, 'Maya Roberts');
    });

    test('a missing, unapproved or malformed one is not found', () async {
      await devotionals().doc('pending').set(doc(approved: false));
      await devotionals().doc('broken').set(doc(body: ''));
      for (final id in ['missing', 'pending', 'broken']) {
        await expectLater(
          repository.getDevotional(id),
          throwsA(isA<DevotionalsException>()
              .having((e) => e.code, 'code', DevotionalsExceptionCode.notFound)
              .having((e) => e.message, 'message',
                  'This devotional is no longer available')),
        );
      }
    });
  });
}
