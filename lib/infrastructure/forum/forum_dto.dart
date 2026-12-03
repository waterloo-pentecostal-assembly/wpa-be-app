import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/forum/entities.dart';
import '../../domain/user_profile/entities.dart';
import '../../services/firebase_storage_service.dart';
import '../common/firestore_data.dart';
import '../common/user_snippet.dart';

/// The name and avatar URL shown for a forum document's author.
typedef ForumAuthor = ({String name, String? imageUrl});

/// A thread's or comment's author: from `user_snippet` (its thumbnail
/// resolved through Storage), or, for documents written by the 3.0.1 app
/// (no snippet, or a malformed one), the legacy `author_name` /
/// `author_image_url`.
Future<ForumAuthor> forumAuthor(
  Map<String, dynamic> data,
  FirebaseStorageService storage,
) async {
  final snippet = data['user_snippet'];
  if (snippet is Map) {
    try {
      final author =
          await parseUserSnippet(Map<String, dynamic>.from(snippet), storage);
      return (name: author.fullName.trim(), imageUrl: author.thumbnailUrl);
    } on ApplicationException catch (e, stackTrace) {
      reportError(e, stackTrace);
    }
  }
  return (
    name: data.optional('author_name', ''),
    imageUrl: data.nullable<String>('author_image_url'),
  );
}

/// The author fields written on a new thread or comment: the standard
/// `user_snippet`, plus the flat `author_name` / `author_image_url` the
/// released 3.0.1 app reads (kept in step by the backend until it is
/// retired). `author_name` must equal the rules' `myFullName()`.
Map<String, dynamic> _authorFields(UserSnippet author) => {
      'author_name': '${author.firstName} ${author.lastName}',
      'author_image_url': author.thumbnailUrl,
      'user_snippet': snippetDocument(author),
    };

Forum forumFromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
  final data = snapshot.data();
  if (!snapshot.exists || data == null) return const Forum.empty();
  return Forum(
    id: snapshot.id,
    title: data.optional('title', ''),
    isFrozen: data.optional('is_frozen', false),
    isReadOnly: data.optional('is_read_only', false),
  );
}

ForumThread threadFromFirestore(
  String forumId,
  String id,
  Map<String, dynamic> data, {
  required ForumAuthor author,
}) {
  return ForumThread(
    id: id,
    forumId: forumId,
    title: data.optional('title', ''),
    authorId: data.optional('author_id', ''),
    authorName: author.name,
    authorImageUrl: author.imageUrl,
    // Pending server timestamps (local writes) read as null; use "now".
    createdAt: data.pendingDate('created_at'),
    updatedAt: data.pendingDate('updated_at'),
    commentCount: data.optionalInt('comment_count'),
    isFrozen: data.optional('is_frozen', false),
    isHidden: data.optional('is_hidden', false),
  );
}

Map<String, dynamic> newThreadDocument(NewThread thread) => {
      'title': thread.title,
      'author_id': thread.authorId,
      ..._authorFields(thread.author),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'comment_count': 0,
      'is_frozen': false,
      'is_hidden': false,
    };

Comment commentFromFirestore(
  String threadId,
  String id,
  Map<String, dynamic> data, {
  required ForumAuthor author,
}) {
  return Comment(
    id: id,
    threadId: threadId,
    body: data.optional('body', ''),
    authorId: data.optional('author_id', ''),
    authorName: author.name,
    authorImageUrl: author.imageUrl,
    createdAt: data.pendingDate('created_at'),
    updatedAt: data.pendingDate('updated_at'),
    parentId: data.nullable<String>('parent_id'),
    isHidden: data.optional('is_hidden', false),
    isDeleted: data.optional('is_deleted', false),
    likedBy: data.stringList('liked_by'),
    reportCount: data.optionalInt('report_count'),
  );
}

Map<String, dynamic> newCommentDocument(NewComment comment) => {
      'thread_id': comment.threadId,
      'body': comment.body,
      'author_id': comment.authorId,
      ..._authorFields(comment.author),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'parent_id': comment.parentId,
      'is_hidden': false,
      'is_deleted': false,
      'liked_by': [],
      'report_count': 0,
    };
