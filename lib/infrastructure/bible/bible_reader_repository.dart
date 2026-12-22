import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/authentication/session.dart';
import '../../domain/bible/entities.dart';
import '../../domain/bible/interfaces.dart';
import '../../domain/common/paging.dart';
import '../common/firestore_data.dart';
import '../common/firestore_page_cursor.dart';
import 'saved_verse_documents.dart';

/// [IBibleReaderRepository] on Firestore:
/// - the preferred version is `users/{uid}.preferred_bible_id`, used only
///   while [IBibleVersionRepository] still offers it;
/// - saved verses (each with an optional note) are documents of
///   `users/{uid}/saved_verses`.
class BibleReaderRepository implements IBibleReaderRepository {
  BibleReaderRepository(
    this._firestore,
    this._session, {
    IBibleVersionRepository? versions,
    DateTime Function()? clock,
  })  : _versions = versions,
        _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final ISession _session;
  final IBibleVersionRepository? _versions;
  final DateTime Function() _clock;

  /// User id -> preferred Bible id, once read or written.
  final Map<String, String?> _preferred = {};

  DocumentReference<Map<String, dynamic>> _user(String userId) =>
      _firestore.collection('users').doc(userId);

  CollectionReference<Map<String, dynamic>> _savedVerses() =>
      _user(_session.requireUser().id).collection('saved_verses');

  /// `null` too when the stored version is no longer offered (the Bible
  /// proxy restricts the versions), so the reader falls back to the series'
  /// version. The stored choice is kept: it applies again if the version
  /// comes back. If the versions can't be loaded, the stored one is tried.
  @override
  Future<String?> getPreferredBibleId() async {
    final id = await _storedPreferredBibleId();
    final versions = _versions;
    if (id == null || versions == null) return id;
    try {
      final offered = await versions.getBibles();
      return offered.any((v) => v.id == id) ? id : null;
    } catch (_) {
      return id; // the reader reports the version list failing
    }
  }

  Future<String?> _storedPreferredBibleId() async {
    final userId = _session.requireUser().id;
    if (_preferred.containsKey(userId)) return _preferred[userId];
    final doc = await _user(userId).get();
    final id = dataOf(doc).nullable<String>('preferred_bible_id');
    return _preferred[userId] = (id == null || id.isEmpty) ? null : id;
  }

  @override
  Future<void> setPreferredBibleId(String? bibleId) async {
    final userId = _session.requireUser().id;
    await _user(userId).update({
      'preferred_bible_id': bibleId ?? FieldValue.delete(),
    });
    _preferred[userId] = bibleId;
  }

  /// One equality filter, served by Firestore's automatic single-field index.
  @override
  Future<List<SavedVerse>> getSavedVersesForContent(String contentId) async {
    final snapshot =
        await _savedVerses().where('content_id', isEqualTo: contentId).get();
    final saved = await parseAllSkippingInvalid(snapshot.docs, parseSavedVerse);
    return saved..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// One equality filter, served by Firestore's automatic single-field index.
  @override
  Future<List<SavedVerse>> getSavedVersesForFeaturedContent(
    String featuredContentId,
  ) async {
    final snapshot = await _savedVerses()
        .where('featured_content_id', isEqualTo: featuredContentId)
        .get();
    final saved = await parseAllSkippingInvalid(snapshot.docs, parseSavedVerse);
    return saved..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<PageResult<SavedVerse>> getSavedVersesPage({
    required int limit,
    PageCursor? after,
  }) async {
    final snapshot = await _savedVerses()
        .orderBy('created_at', descending: true)
        .page(limit: limit, after: after)
        .get();
    return PageResult(
      items: await parseAllSkippingInvalid(snapshot.docs, parseSavedVerse),
      nextCursor: nextCursorFor(snapshot, limit),
    );
  }

  @override
  Future<SavedVerse> addSavedVerse(NewSavedVerse v) async {
    final ref = await _savedVerses().add(newSavedVerseDocument(v));
    final now = _clock();
    return SavedVerse(
      id: ref.id,
      verseIds: v.verseIds,
      reference: v.reference,
      note: v.note,
      origin: v.origin,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<void> setNote({
    required String savedVerseId,
    required String? note,
  }) async {
    await _savedVerses().doc(savedVerseId).update({
      'note': note,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteSavedVerse(String savedVerseId) async {
    await _savedVerses().doc(savedVerseId).delete();
  }
}
