import '../../domain/authentication/entities.dart';
import '../../domain/user_profile/entities.dart';
import '../../services/firebase_storage_service.dart';
import 'firestore_data.dart';

/// Parses a `user_snippet` map (or a `users/{uid}` document, which has the
/// same fields). The avatar URL is best-effort: a missing image must not
/// fail the document. Contract: `docs/firestore/user_snippets.md`.
Future<UserSnippet> parseUserSnippet(
  Map<String, dynamic> snippet,
  FirebaseStorageService storage,
) async {
  final thumbnail = snippet.nullable<String>('thumbnail');
  return UserSnippet(
    firstName: snippet.require<String>('first_name'),
    lastName: snippet.require<String>('last_name'),
    thumbnailUrl: await storage.tryGetDownloadUrl(thumbnail),
    thumbnail: thumbnail,
  );
}

/// The `user_snippet` map for [user]: exactly their profile's
/// `first_name`, `last_name` and `thumbnail` (the rules compare them).
Map<String, dynamic> userSnippetDocument(LocalUser user) =>
    snippetDocument(UserSnippet.of(user));

/// The `user_snippet` map for [snippet].
Map<String, dynamic> snippetDocument(UserSnippet snippet) => {
      'first_name': snippet.firstName,
      'last_name': snippet.lastName,
      'thumbnail': snippet.thumbnail,
    };

/// The `user_snippet` stored on anonymous posts instead of the author's.
/// Kept (rather than leaving the field out) because the released 3.0.1 app
/// fails a whole post list on a post without one.
Map<String, dynamic> get anonymousSnippetDocument =>
    snippetDocument(UserSnippet.anonymous);
