/// Every feature the app gates, with the `feature_flags/{key}` document that
/// controls it.
///
/// [defaultEnabled] applies while flags are loading, when the document is
/// missing or malformed, and when flags can't be read. Gate an unreleased
/// feature with `false` so it stays hidden unless admins turn it on; gate a
/// released feature (a kill switch) with `true` so a missing document or a
/// read failure never takes it away.
///
/// Keys are a contract with the admin portal and the documents in Firestore:
/// don't rename them. Remove a value (and its checks) once the feature is
/// fully released and the gate is no longer needed.
enum Feature {
  /// Community devotionals: the home carousel, the Community tab's
  /// Devotionals section and the devotional screen.
  devotionals('devotionals', defaultEnabled: false);

  const Feature(this.key, {required this.defaultEnabled});

  final String key;
  final bool defaultEnabled;
}
