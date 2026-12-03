import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/forum/entities.dart';
import '../../domain/forum/exceptions.dart';
import '../../domain/forum/interfaces.dart';
import '../../services/firebase_storage_service.dart';
import 'forum_dto.dart';

class ForumRepository implements IForumRepository {
  ForumRepository(this._firestore, this._storage);

  final FirebaseFirestore _firestore;
  final FirebaseStorageService _storage;

  Future<ForumThread> _parseThread(
    String forumId,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data()!;
    return threadFromFirestore(forumId, doc.id, data,
        author: await forumAuthor(data, _storage));
  }

  DocumentReference<Map<String, dynamic>> _forum(String forumId) =>
      _firestore.collection('forums').doc(forumId);

  CollectionReference<Map<String, dynamic>> _threads(String forumId) =>
      _forum(forumId).collection('threads');

  DocumentReference<Map<String, dynamic>> _thread(
    String threadId,
    String forumId,
  ) =>
      _threads(forumId).doc(threadId);

  DocumentReference<Map<String, dynamic>> _comment(
    String commentId,
    String threadId,
    String forumId,
  ) =>
      _thread(threadId, forumId).collection('comments').doc(commentId);

  @override
  Stream<Forum> watchForum(String forumId) =>
      _forum(forumId).snapshots().map(forumFromFirestore);

  @override
  Stream<List<ForumThread>> watchThreads(String forumId,
      {bool isAdmin = false}) {
    // Hidden threads are not filtered out for non-admins (unchanged behaviour;
    // the filter was disabled before the refactor).
    return _threads(forumId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .asyncMap((snapshot) => Future.wait(
            snapshot.docs.map((doc) => _parseThread(forumId, doc))));
  }

  @override
  Stream<ForumThread?> watchThread(String threadId, String forumId) =>
      _thread(threadId, forumId).snapshots().asyncMap((doc) async =>
          doc.exists && doc.data() != null
              ? await _parseThread(forumId, doc)
              : null);

  @override
  Future<String> createThread(NewThread thread) async {
    final ref = _threads(thread.forumId).doc();
    await ref.set(newThreadDocument(thread));
    return ref.id;
  }

  @override
  Future<void> freezeThread(
          String threadId, String forumId, bool isFrozen) async =>
      _thread(threadId, forumId).update({'is_frozen': isFrozen});

  @override
  Future<void> hideThread(
          String threadId, String forumId, bool isHidden) async =>
      _thread(threadId, forumId).update({'is_hidden': isHidden});

  @override
  Future<void> updateThread(
          String threadId, String forumId, String newTitle) async =>
      _thread(threadId, forumId).update({
        'title': newTitle,
        'updated_at': FieldValue.serverTimestamp(),
      });

  @override
  Stream<List<Comment>> watchComments(String threadId, String forumId) =>
      _thread(threadId, forumId)
          .collection('comments')
          .orderBy('created_at', descending: false)
          .snapshots()
          .asyncMap((snapshot) => Future.wait(snapshot.docs.map((doc) async =>
              commentFromFirestore(threadId, doc.id, doc.data(),
                  author: await forumAuthor(doc.data(), _storage)))));

  @override
  Future<void> addComment(NewComment comment, String forumId) async {
    final threadRef = _thread(comment.threadId, forumId);
    await _firestore.runTransaction((transaction) async {
      final threadSnapshot = await transaction.get(threadRef);
      if (!threadSnapshot.exists) {
        throw const ForumException(
          code: ForumExceptionCode.threadNotFound,
          message: 'This thread no longer exists',
        );
      }
      transaction.set(
        threadRef.collection('comments').doc(),
        newCommentDocument(comment),
      );
      transaction.update(threadRef, {'comment_count': FieldValue.increment(1)});
    });
  }

  @override
  Future<void> deleteComment(
          String commentId, String threadId, String forumId) async =>
      _comment(commentId, threadId, forumId).update({'is_deleted': true});

  @override
  Future<void> reportComment(
    String commentId,
    String threadId,
    String forumId,
    String reason,
  ) async =>
      _comment(commentId, threadId, forumId)
          .update({'report_count': FieldValue.increment(1)});

  @override
  Future<void> likeComment(
    String commentId,
    String threadId,
    String forumId,
    String userId,
  ) async =>
      _comment(commentId, threadId, forumId).update({
        'liked_by': FieldValue.arrayUnion([userId]),
      });

  @override
  Future<void> unlikeComment(
    String commentId,
    String threadId,
    String forumId,
    String userId,
  ) async =>
      _comment(commentId, threadId, forumId).update({
        'liked_by': FieldValue.arrayRemove([userId]),
      });

  @override
  Future<void> updateComment(
    String commentId,
    String threadId,
    String forumId,
    String newBody,
  ) async =>
      _comment(commentId, threadId, forumId).update({
        'body': newBody,
        'updated_at': FieldValue.serverTimestamp(),
      });
}
