import 'package:equatable/equatable.dart';

import '../user_profile/entities.dart';

/// Content featured on the home screen for a while (`featured_content/{id}`),
/// written by admins. Every kind is about a Bible passage, which the app
/// reads in the user's version and lets them save.
sealed class FeaturedContent extends Equatable {
  const FeaturedContent({
    required this.id,
    required this.passageId,
    required this.reference,
    required this.startDate,
    required this.endDate,
  });

  final String id;

  /// Bible API passage id, e.g. `COL.1.3-COL.1.8`.
  final String passageId;

  /// e.g. `Colossians 1:3-8`.
  final String reference;

  /// Featured from [startDate] until [endDate], both included.
  final DateTime startDate;
  final DateTime endDate;
}

/// A featured Bible passage with a note about it (`type: 'verse'`).
final class FeaturedVerse extends FeaturedContent {
  const FeaturedVerse({
    required super.id,
    required super.passageId,
    required super.reference,
    required this.note,
    required super.startDate,
    required super.endDate,
  });

  /// A note about the passage ('' when there is none).
  final String note;

  @override
  List<Object?> get props =>
      [id, passageId, reference, note, startDate, endDate];
}

/// A message from a pastor about a Bible passage
/// (`type: 'pastors_encouragement'`).
final class PastorsEncouragement extends FeaturedContent {
  const PastorsEncouragement({
    required super.id,
    required super.passageId,
    required super.reference,
    required this.title,
    required this.body,
    required this.authorId,
    this.author,
    required super.startDate,
    required super.endDate,
  });

  /// e.g. `Rest`.
  final String title;

  /// The message.
  final String body;

  /// `users/{uid}` of the pastor who wrote it ('' when unknown).
  final String authorId;

  /// The pastor's name and photo; `null` when unknown or unreadable.
  final UserSnippet? author;

  @override
  List<Object?> get props => [
        id,
        passageId,
        reference,
        title,
        body,
        authorId,
        author,
        startDate,
        endDate,
      ];
}
