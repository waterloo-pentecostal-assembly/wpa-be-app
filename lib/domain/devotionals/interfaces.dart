import '../common/paging.dart';
import 'entities.dart';

/// Read access to published devotionals.
abstract class IDevotionalsRepository {
  /// Approved devotionals published by now, newest first, starting after
  /// [after].
  Future<PageResult<Devotional>> getDevotionals({
    required int limit,
    PageCursor? after,
  });

  /// One approved devotional. Throws `DevotionalsException(notFound)` when it
  /// is missing, not approved or malformed.
  Future<Devotional> getDevotional(String id);
}
