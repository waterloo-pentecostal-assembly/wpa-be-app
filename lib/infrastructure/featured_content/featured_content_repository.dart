import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/common/error_reporting.dart';
import '../../domain/featured_content/entities.dart';
import '../../domain/featured_content/exceptions.dart';
import '../../domain/featured_content/interfaces.dart';
import '../../domain/user_profile/entities.dart';
import '../../services/firebase_storage_service.dart';
import '../common/firestore_data.dart';
import '../common/user_snippet.dart';

/// `type` of featured verses in `featured_content`.
const kFeaturedVerseType = 'verse';

/// `type` of pastor's encouragements in `featured_content`.
const kPastorsEncouragementType = 'pastors_encouragement';

/// The `type`s the app shows; documents of other types are ignored.
const kFeaturedContentTypes = [kFeaturedVerseType, kPastorsEncouragementType];

/// Parses a `featured_content/{id}` document of a known `type`. Every type
/// needs `passage_id` (non-empty), `reference`, `start_date` and `end_date`.
/// A verse's `note` is optional; an encouragement needs a `title` and a
/// `body` (non-empty), and has an optional `author_uid`, whose
/// [PastorsEncouragement.author] is filled in by [author].
Future<FeaturedContent> parseFeaturedContent(
  DocumentSnapshot doc, {
  required Future<UserSnippet?> Function(String uid) author,
}) async {
  final data = dataOf(doc);
  final passageId = data.require<String>('passage_id').trim();
  if (passageId.isEmpty) throw const FormatException('Empty passage_id');
  final reference = data.require<String>('reference').trim();
  final startDate = data.requireDate('start_date');
  final endDate = data.requireDate('end_date');
  switch (data['type']) {
    case kFeaturedVerseType:
      return FeaturedVerse(
        id: doc.id,
        passageId: passageId,
        reference: reference,
        note: data.optional('note', '').trim(),
        startDate: startDate,
        endDate: endDate,
      );
    case kPastorsEncouragementType:
      final title = data.require<String>('title').trim();
      final body = data.require<String>('body').trim();
      if (title.isEmpty || body.isEmpty) {
        throw const FormatException('Empty title or body');
      }
      final authorId = data.optional('author_uid', '').trim();
      return PastorsEncouragement(
        id: doc.id,
        passageId: passageId,
        reference: reference,
        title: title,
        body: body,
        authorId: authorId,
        author: authorId.isEmpty ? null : await author(authorId),
        startDate: startDate,
        endDate: endDate,
      );
    case final type:
      throw FormatException('Unknown featured content type: $type');
  }
}

/// [IFeaturedContentRepository] on Firestore. A pastor's name and photo are
/// read from their `users/{uid}` document (once per app session).
class FeaturedContentRepository implements IFeaturedContentRepository {
  FeaturedContentRepository(
    this._firestore,
    this._storage, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final FirebaseStorageService _storage;
  final DateTime Function() _clock;

  /// Most documents shown at once (malformed ones are skipped).
  static const _limit = 10;

  final _authors = <String, Future<UserSnippet?>>{};

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('featured_content');

  /// Documents of a known type whose dates include now
  /// (`start_date <= now <= end_date`), latest start first. Composite index:
  /// `type` ascending, `start_date` descending, `end_date` ascending.
  @override
  Future<List<FeaturedContent>> getCurrentContent() async {
    final now = Timestamp.fromDate(_clock());
    final snapshot = await _collection
        .where('type', whereIn: kFeaturedContentTypes)
        .where('start_date', isLessThanOrEqualTo: now)
        .where('end_date', isGreaterThanOrEqualTo: now)
        .orderBy('start_date', descending: true)
        .limit(_limit)
        .get();
    return parseAllSkippingInvalid(snapshot.docs, _parse);
  }

  @override
  Future<FeaturedContent> getContent(String id) async {
    final doc = await _collection.doc(id).get();
    final type = doc.data()?['type'];
    if (!kFeaturedContentTypes.contains(type)) {
      throw FeaturedContentException(
        code: FeaturedContentExceptionCode.notFound,
        message: 'This is no longer available',
        details: 'featured_content/$id',
      );
    }
    return _parse(doc);
  }

  Future<FeaturedContent> _parse(DocumentSnapshot doc) =>
      parseFeaturedContent(doc, author: _author);

  /// The pastor's name and photo, or `null` when their user document is
  /// missing or malformed, or (reported, and read again next time) when it
  /// can't be read.
  Future<UserSnippet?> _author(String uid) =>
      _authors[uid] ??= _readAuthor(uid);

  Future<UserSnippet?> _readAuthor(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return null;
      return await parseUserSnippet(data, _storage);
    } on FirebaseException catch (e, stackTrace) {
      _authors.remove(uid)?.ignore();
      reportError(e, stackTrace);
      return null;
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      return null;
    }
  }
}
