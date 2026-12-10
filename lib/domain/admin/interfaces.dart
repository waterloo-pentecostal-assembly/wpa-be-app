import '../authentication/entities.dart';
import '../prayer_requests/entities.dart';
import '../testimonies/entities.dart';

/// Admin-only operations.
abstract class IAdminService {
  Future<void> verifyUser({required String userId});
  Future<List<LocalUser>> getUnverifiedUsers();

  /// Deletes the `users/{id}` document of an unverified user.
  Future<void> deleteUnverifiedUsers({required String userId});

  Future<void> approvePrayerRequest({required String prayerRequestId});

  /// Marks the post rejected (`is_rejected`); it isn't deleted, so its
  /// author still sees it, as rejected.
  Future<void> rejectPrayerRequest({required String prayerRequestId});
  Future<List<PrayerRequest>> getUnapprovedPrayerRequest();

  Future<void> approveTestimony({required String testimonyId});

  /// Marks the testimony rejected; see [rejectPrayerRequest].
  Future<void> rejectTestimony({required String testimonyId});
  Future<List<Testimony>> getUnapprovedTestimonies();
}
