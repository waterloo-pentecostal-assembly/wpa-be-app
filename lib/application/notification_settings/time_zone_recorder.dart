import 'dart:async';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/session.dart';
import '../../domain/common/exceptions.dart';
import '../../domain/notification_settings/interfaces.dart';

/// Keeps the signed-in user's time zone (`time_zone` in their notification
/// settings) set to the device's, so the daily reminder follows them when
/// they travel. Checks:
/// - when a user's session starts: the app launches signed in, or signs in;
/// - each time the app comes back from the background ([appShown]).
///
/// The zone is only written when it changed; a zone already saved in this
/// session isn't checked against Firestore again. Best-effort: a failure is
/// reported, never shown to the user.
class TimeZoneRecorder {
  TimeZoneRecorder(this._deviceTimeZone, this._settings, this._session) {
    _sessionSub = _session.changes.listen(_onSessionChanged);
    _onSessionChanged(_session.currentUser);
  }

  final IDeviceTimeZone _deviceTimeZone;
  final INotificationSettingsService _settings;
  final ISession _session;
  late final StreamSubscription<LocalUser?> _sessionSub;
  String? _userId;

  /// The zone saved (or found saved) for [_userId] in this session.
  String? _synced;

  /// The app returned to the foreground after being in the background.
  void appShown() {
    final user = _session.currentUser;
    if (user != null) unawaited(_sync(user.id));
  }

  void _onSessionChanged(LocalUser? user) {
    // Profile changes republish the same user; only a new session counts.
    if (user?.id == _userId) return;
    _userId = user?.id;
    _synced = null;
    if (user != null) unawaited(_sync(user.id));
  }

  Future<void> _sync(String userId) async {
    try {
      final zone = await _deviceTimeZone.current();
      if (zone == null || zone == _synced) return;
      await _settings.syncTimeZone(zone);
      // Signed out or switched user while this ran: don't mark it synced.
      if (_userId == userId) _synced = zone;
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
    }
  }

  Future<void> close() => _sessionSub.cancel();
}
