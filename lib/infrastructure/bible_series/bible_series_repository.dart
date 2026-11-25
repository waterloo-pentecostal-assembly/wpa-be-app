import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/authentication/session.dart';
import '../../domain/bible_series/entities.dart';
import '../../domain/bible_series/exceptions.dart';
import '../../domain/bible_series/interfaces.dart';
import '../../services/firebase_storage_service.dart';
import '../common/firestore_data.dart';
import 'bible_series_documents.dart';

class BibleSeriesRepository implements IBibleSeriesRepository {
  BibleSeriesRepository(
    this._firestore,
    this._firebaseStorageService,
    this._session,
  );

  final FirebaseFirestore _firestore;
  final FirebaseStorageService _firebaseStorageService;
  final ISession _session;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('bible_series');

  @override
  Future<List<BibleSeries>> getBibleSeries({
    required int limit,
    bool isActive = false,
  }) async {
    final isAdmin = _session.currentUser?.isAdmin ?? false;
    Query<Map<String, dynamic>> query =
        _collection.orderBy('start_date', descending: true);
    if (!isAdmin) query = query.where('is_visible', isEqualTo: true);
    if (isActive) query = query.where('is_active', isEqualTo: true);
    final snapshot = await query.limit(limit).get();
    return parseAllSkippingInvalid(
        snapshot.docs, (doc) => parseBibleSeries(doc, _firebaseStorageService));
  }

  @override
  Future<BibleSeries> getBibleSeriesDetails({
    required String bibleSeriesId,
  }) async {
    final document = await _collection.doc(bibleSeriesId).get();
    if (document.data() == null) {
      throw BibleSeriesException(
        code: BibleSeriesExceptionCode.noSeriesContent,
        message: 'Unable to find requested Bible Series',
        details: 'Bible series $bibleSeriesId not found',
      );
    }
    return parseBibleSeries(document, _firebaseStorageService);
  }

  @override
  Future<SeriesContent> getContentDetails({
    required String bibleSeriesId,
    required String seriesContentId,
  }) async {
    final document = await _collection
        .doc(bibleSeriesId)
        .collection('series_content')
        .doc(seriesContentId)
        .get();
    if (document.data() == null) {
      throw const BibleSeriesException(
        code: BibleSeriesExceptionCode.noContentInfo,
        message: 'Cannot find content details',
      );
    }
    return parseSeriesContent(document);
  }

  /// Whether any visible series is flagged active. Asks for the flag directly
  /// rather than reading the newest series' flag, so an upcoming (newer,
  /// inactive) series doesn't hide the running one. Equality filters only, so
  /// no composite index is needed.
  @override
  Future<bool> hasActiveBibleSeries() async {
    final snapshot = await _collection
        .where('is_visible', isEqualTo: true)
        .where('is_active', isEqualTo: true)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }
}
