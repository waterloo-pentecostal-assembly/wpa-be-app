import 'entities.dart';

/// Read access to the admin-configured feature gates.
abstract class IFeatureFlagsRepository {
  /// Every well-formed flag by key, emitted on subscribe and whenever an
  /// admin changes one. Requires a signed-in user.
  Stream<Map<String, FeatureFlag>> watchFlags();
}
