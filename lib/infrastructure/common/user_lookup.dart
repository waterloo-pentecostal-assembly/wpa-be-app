import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/common/error_reporting.dart';
import '../../domain/user_profile/entities.dart';
import '../../services/firebase_storage_service.dart';
import 'user_snippet.dart';

/// Reads the name and photo of the people who wrote content shown in the app
/// (pastors, devotional writers) from `users/{uid}`, once per app session.
class UserSnippetLookup {
  UserSnippetLookup(this._firestore, this._storage);

  final FirebaseFirestore _firestore;
  final FirebaseStorageService _storage;
  final _snippets = <String, Future<UserSnippet?>>{};

  /// The user's name and photo, or `null` when their document is missing or
  /// malformed, or (reported, and read again next time) when it can't be
  /// read.
  Future<UserSnippet?> call(String uid) => _snippets[uid] ??= _read(uid);

  Future<UserSnippet?> _read(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return null;
      return await parseUserSnippet(data, _storage);
    } on FirebaseException catch (e, stackTrace) {
      _snippets.remove(uid)?.ignore();
      reportError(e, stackTrace);
      return null;
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      return null;
    }
  }
}
