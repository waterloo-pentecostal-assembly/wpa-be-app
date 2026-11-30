import 'package:equatable/equatable.dart';

import '../user_profile/entities.dart';

/// A reflection written by someone in the church and approved for everyone
/// to read (`devotionals/{id}`).
class Devotional extends Equatable {
  const Devotional({
    required this.id,
    required this.title,
    required this.body,
    required this.reference,
    required this.publishedAt,
    this.authorId,
    this.author,
  });

  final String id;
  final String title;

  /// The reflection itself; paragraphs are separated by blank lines.
  final String body;

  /// Scripture reference it reflects on, e.g. `Psalm 46:10` (`''` when none).
  final String reference;

  /// When it was (or will be) published; the list shows newest first.
  final DateTime publishedAt;

  /// `users/{uid}` of the writer, when known.
  final String? authorId;

  /// The writer's name and photo, when their user document could be read.
  final UserSnippet? author;

  @override
  List<Object?> get props =>
      [id, title, body, reference, publishedAt, authorId, author];
}
