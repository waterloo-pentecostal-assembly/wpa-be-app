import 'entities.dart';
import 'exceptions.dart';

/// Content featured on the home screen (`featured_content`).
abstract class IFeaturedContentRepository {
  /// Everything featured now (its `start_date` and `end_date` include now),
  /// the most recently started first. Empty when nothing is.
  Future<List<FeaturedContent>> getCurrentContent();

  /// Featured content by id (current or not). Throws a
  /// [FeaturedContentException] when there is none.
  Future<FeaturedContent> getContent(String id);
}
