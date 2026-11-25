import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/bible/entities.dart';
import '../common/firestore_data.dart';

/// Parses a `users/{uid}/saved_verses/{id}` document. A missing, empty or
/// non-string `note` reads as no note; `verse_ids` is required, and so is the
/// origin: `featured_content_id`, or else `series_id` and `content_id`.
SavedVerse parseSavedVerse(DocumentSnapshot doc) {
  final data = dataOf(doc);
  final verseIds = data.stringList('verse_ids');
  if (verseIds.isEmpty) throw const FormatException('No verse_ids');
  final note = data.nullable<String>('note');
  final createdAt = data.pendingDate('created_at');
  return SavedVerse(
    id: doc.id,
    verseIds: verseIds,
    reference: data.optional('reference', ''),
    note: note == null || note.trim().isEmpty ? null : note,
    origin: _parseOrigin(data),
    createdAt: createdAt,
    updatedAt: toDateTime(data['updated_at'], fallback: createdAt),
  );
}

SavedVerseOrigin _parseOrigin(Map<String, dynamic> data) {
  final featuredId = data.optional('featured_content_id', '');
  if (featuredId.isNotEmpty) {
    return FeaturedContentOrigin(featuredContentId: featuredId);
  }
  return SeriesDayOrigin(
    seriesId: data.require<String>('series_id'),
    contentId: data.require<String>('content_id'),
    seriesTitle: data.optional('series_title', ''),
    day: data.nullable<num>('day')?.toInt(),
  );
}

/// The document written for a new saved verse. `note` is always written
/// (`null` when there is none); dates are server timestamps.
Map<String, dynamic> newSavedVerseDocument(NewSavedVerse v) => {
      'verse_ids': v.verseIds,
      'reference': v.reference,
      'note': v.note,
      ...switch (v.origin) {
        SeriesDayOrigin(
          :final seriesId,
          :final contentId,
          :final seriesTitle,
          :final day
        ) =>
          {
            'series_id': seriesId,
            'content_id': contentId,
            'series_title': seriesTitle,
            if (day != null) 'day': day,
          },
        FeaturedContentOrigin(:final featuredContentId) => {
            'featured_content_id': featuredContentId,
          },
      },
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
