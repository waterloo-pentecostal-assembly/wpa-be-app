import 'package:equatable/equatable.dart';

import '../authentication/entities.dart';

/// A user's name and photo as copied onto the documents they own
/// (`user_snippet`: prayer requests, testimonies, forum threads and
/// comments, bug reports, challenge group entries), or read live for
/// authors of admin content. See `docs/firestore/user_snippets.md`.
class UserSnippet extends Equatable {
  const UserSnippet({
    required this.firstName,
    required this.lastName,
    required this.thumbnailUrl,
    required this.thumbnail,
  });

  /// [user]'s current name and photo.
  UserSnippet.of(LocalUser user)
      : this(
          firstName: user.firstName,
          lastName: user.lastName,
          thumbnailUrl: user.thumbnailUrl,
          thumbnail: user.thumbnail,
        );

  /// Shown for, and stored on, anonymous posts: no personal data.
  static const anonymous = UserSnippet(
    firstName: 'Anonymous',
    lastName: '',
    thumbnailUrl: null,
    thumbnail: null,
  );

  final String firstName;
  final String lastName;
  final String? thumbnailUrl;
  final String? thumbnail;

  String get fullName => '$firstName $lastName';

  @override
  List<Object?> get props => [firstName, lastName, thumbnailUrl, thumbnail];
}
