import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/common/error_reporting.dart';
import '../../domain/common/paging.dart';
import '../../domain/devotionals/entities.dart';
import '../../domain/devotionals/exceptions.dart';
import '../../domain/devotionals/interfaces.dart';
import '../../domain/user_profile/entities.dart';
import '../../services/firebase_storage_service.dart';
import '../common/firestore_data.dart';
import '../common/firestore_page_cursor.dart';
import '../common/user_lookup.dart';

/// Parses an approved `devotionals/{id}` document. `title` and `body` must be
/// non-blank and `published_at` set; `reference` and `author_uid` are
/// optional, and [author] fills in the writer's name and photo.
Future<Devotional> parseDevotional(
  DocumentSnapshot doc, {
  required Future<UserSnippet?> Function(String uid) author,
}) async {
  final data = dataOf(doc);
  if (data['is_approved'] != true) {
    throw const FormatException('Devotional is not approved');
  }
  String text(String key) {
    final value = data.require<String>(key).trim();
    if (value.isEmpty) throw FormatException('Empty $key');
    return value;
  }

  final authorId = data.optional('author_uid', '').trim();
  return Devotional(
    id: doc.id,
    title: text('title'),
    body: text('body'),
    reference: data.optional('reference', '').trim(),
    publishedAt: data.requireDate('published_at'),
    authorId: authorId.isEmpty ? null : authorId,
    author: authorId.isEmpty ? null : await author(authorId),
  );
}

/// [IDevotionalsRepository] on Firestore. Writers' names and photos are read
/// from their `users/{uid}` documents (once per app session).
class DevotionalsRepository implements IDevotionalsRepository {
  DevotionalsRepository(
    this._firestore,
    FirebaseStorageService storage, {
    DateTime Function()? clock,
  })  : _author = UserSnippetLookup(_firestore, storage),
        _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final DateTime Function() _clock;
  final UserSnippetLookup _author;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('devotionals');

  /// Composite index: `is_approved` ascending, `published_at` descending.
  /// Devotionals with a future `published_at` appear from then on.
  @override
  Future<PageResult<Devotional>> getDevotionals({
    required int limit,
    PageCursor? after,
  }) async {
    final snapshot = await _collection
        .where('is_approved', isEqualTo: true)
        .where('published_at',
            isLessThanOrEqualTo: Timestamp.fromDate(_clock()))
        .orderBy('published_at', descending: true)
        .page(limit: limit, after: after)
        .get();
    return PageResult(
      items: await parseAllSkippingInvalid(snapshot.docs, _parse),
      nextCursor: nextCursorFor(snapshot, limit),
    );
  }

  @override
  Future<Devotional> getDevotional(String id) async {
    final notFound = DevotionalsException(
      code: DevotionalsExceptionCode.notFound,
      message: 'This devotional is no longer available',
      details: 'devotionals/$id',
    );
    final DocumentSnapshot doc;
    try {
      doc = await _collection.doc(id).get();
    } on FirebaseException catch (e) {
      // Unapproved devotionals are not readable by others.
      if (e.code == 'permission-denied') throw notFound;
      rethrow;
    }
    if (!doc.exists) throw notFound;
    try {
      return await _parse(doc);
    } catch (e, stackTrace) {
      // Not approved (an admin reading it) or malformed.
      reportError(
          MalformedDocumentException(doc.reference.path, e), stackTrace);
      throw notFound;
    }
  }

  Future<Devotional> _parse(DocumentSnapshot doc) =>
      parseDevotional(doc, author: _author.call);
}
