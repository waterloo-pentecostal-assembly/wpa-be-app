import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/session.dart';
import '../../domain/common/exceptions.dart';
import '../../domain/feature_flags/entities.dart';
import '../../domain/feature_flags/features.dart';
import '../../domain/feature_flags/interfaces.dart';
import '../../domain/feature_flags/policies.dart';

class FeatureFlagsState extends Equatable {
  const FeatureFlagsState({
    required this.appVersion,
    this.overrides = const {},
    this.user,
    this.flags = const {},
    this.isLoaded = false,
  });

  /// The running app version, checked against `min_app_version`.
  final String appVersion;

  /// Build-time overrides (development and QA only; empty in prod).
  final Map<Feature, bool> overrides;

  /// The signed-in user the flags are evaluated for.
  final LocalUser? user;

  /// Well-formed flags by key.
  final Map<String, FeatureFlag> flags;

  /// Whether the flags have been read (or failed to be) for this session.
  /// Until then every feature has its default (or its override).
  final bool isLoaded;

  /// Whether [user] gets [feature] (see `isFeatureEnabled`).
  bool isEnabled(Feature feature) => isFeatureEnabled(
        feature: feature,
        flag: flags[feature.key],
        user: user,
        appVersion: appVersion,
        overrides: overrides,
      );

  FeatureFlagsState _copyWith({
    LocalUser? user,
    Map<String, FeatureFlag>? flags,
    bool? isLoaded,
  }) =>
      FeatureFlagsState(
        appVersion: appVersion,
        overrides: overrides,
        user: user ?? this.user,
        flags: flags ?? this.flags,
        isLoaded: isLoaded ?? this.isLoaded,
      );

  @override
  List<Object?> get props => [appVersion, overrides, user, flags, isLoaded];
}

/// App-scope feature gates for the signed-in user.
///
/// Listens to the flags while someone is signed in (reading them needs a
/// signed-in user), so an admin's change applies without a restart.
/// Re-evaluates when the user changes (e.g. becomes an admin).
///
/// A read failure is reported and keeps the last flags (the defaults if none
/// were read). The listener is dropped, and a new one is started on the next
/// session event with a signed-in user, so a transient failure doesn't
/// leave the app on stale flags until sign-out. Retries follow session
/// events only, never a timer, so they can't spin.
///
/// Sign-out cancels the listener and resets every feature to its default,
/// so one user's access never carries over to the next.
class FeatureFlagsCubit extends Cubit<FeatureFlagsState> {
  FeatureFlagsCubit({
    required IFeatureFlagsRepository repository,
    required ISession session,
    required String appVersion,
    Map<Feature, bool> overrides = const {},
  })  : _repository = repository,
        super(FeatureFlagsState(appVersion: appVersion, overrides: overrides)) {
    _sessionSub = session.changes.listen(_onUser);
    _onUser(session.currentUser);
  }

  final IFeatureFlagsRepository _repository;
  late final StreamSubscription<LocalUser?> _sessionSub;
  StreamSubscription<Map<String, FeatureFlag>>? _flagsSub;

  void _onUser(LocalUser? user) {
    if (user == null) {
      _flagsSub?.cancel();
      _flagsSub = null;
      emit(FeatureFlagsState(
        appVersion: state.appVersion,
        overrides: state.overrides,
      ));
      return;
    }
    emit(state._copyWith(user: user));
    _flagsSub ??= _subscribe();
  }

  StreamSubscription<Map<String, FeatureFlag>> _subscribe() {
    late final StreamSubscription<Map<String, FeatureFlag>> sub;
    sub = _repository.watchFlags().listen(
      (flags) => emit(state._copyWith(flags: flags, isLoaded: true)),
      onError: (Object e, StackTrace stackTrace) {
        reportError(e, stackTrace);
        emit(state._copyWith(isLoaded: true));
        // Drop the failed listener (only if it is still the current one) so
        // the next signed-in session event subscribes again.
        if (identical(_flagsSub, sub)) _flagsSub = null;
        sub.cancel();
      },
    );
    return sub;
  }

  @override
  Future<void> close() async {
    await _sessionSub.cancel();
    await _flagsSub?.cancel();
    return super.close();
  }
}
