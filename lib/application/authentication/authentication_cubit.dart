import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/interfaces.dart';
import '../../domain/authentication/session.dart';
import '../common/load_status.dart';
import '../../domain/common/exceptions.dart';

enum AuthStatus {
  unknown,
  unauthenticated,

  /// Signed in for the first time: needs a name to finish signing up.
  needsProfile,

  /// Signed up, waiting for an admin (a pastor) to approve.
  awaitingApproval,

  /// The sign-up was rejected while waiting (the profile was deleted).
  notApproved,
  authenticated,
}

class AuthenticationState extends Equatable {
  const AuthenticationState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pending,
    this.email,
    this.errorMessage,
    this.errorId = 0,
  });

  final AuthStatus status;

  /// The approved user ([AuthStatus.authenticated]).
  final LocalUser? user;

  /// The account waiting for approval ([AuthStatus.awaitingApproval]).
  final PendingAccount? pending;

  /// The signed-in email while there's no profile ([AuthStatus.needsProfile],
  /// [AuthStatus.notApproved]).
  final String? email;

  /// One-shot error (e.g. account deletion failed); see [errorId].
  final String? errorMessage;
  final int errorId;

  bool get isAdmin => user?.isAdmin ?? false;

  /// Signed in, but not (yet) allowed into the app.
  bool get isWaiting => const {
        AuthStatus.needsProfile,
        AuthStatus.awaitingApproval,
        AuthStatus.notApproved,
      }.contains(status);

  /// The signed-in email in any signed-in state.
  String? get signedInEmail => user?.email ?? pending?.email ?? email;

  @override
  List<Object?> get props =>
      [status, user, pending, email, errorMessage, errorId];
}

/// App-wide authentication state, driven by the facade's account statuses
/// and the [ISession]. While an account waits for approval its profile is
/// watched, so approval lets the person straight in.
class AuthenticationCubit extends Cubit<AuthenticationState> {
  AuthenticationCubit(this._facade, this._session)
      : super(const AuthenticationState()) {
    _sessionSub = _session.changes.listen(_onSessionChanged);
    _accountSub = _facade.accountChanges.listen(_apply);
  }

  final IAuthenticationFacade _facade;
  final ISession _session;
  late final StreamSubscription<LocalUser?> _sessionSub;
  late final StreamSubscription<AccountStatus> _accountSub;
  StreamSubscription<AccountStatus>? _watchSub;

  void _onSessionChanged(LocalUser? user) {
    if (isClosed) return;
    if (user != null) {
      _apply(Approved(user));
    } else if (state.status == AuthStatus.authenticated) {
      emit(const AuthenticationState(status: AuthStatus.unauthenticated));
    }
  }

  void _apply(AccountStatus status) {
    if (isClosed) return;
    switch (status) {
      case SignedOut():
        _stopWatching();
        if (state.status != AuthStatus.unauthenticated) {
          emit(const AuthenticationState(status: AuthStatus.unauthenticated));
        }
      case Approved(:final user):
        _stopWatching();
        emit(AuthenticationState(status: AuthStatus.authenticated, user: user));
      case AwaitingApproval(:final account):
        emit(AuthenticationState(
          status: AuthStatus.awaitingApproval,
          pending: account,
        ));
        _startWatching();
      case ProfileMissing(:final email):
        // Deleted while waiting: an admin rejected the sign-up.
        final rejected = state.status == AuthStatus.awaitingApproval ||
            state.status == AuthStatus.notApproved;
        if (rejected) _stopWatching();
        emit(AuthenticationState(
          status: rejected ? AuthStatus.notApproved : AuthStatus.needsProfile,
          email: email,
        ));
    }
  }

  void _startWatching() {
    _watchSub ??= _facade.watchAccount().listen(
          _apply,
          onError: (Object e, StackTrace stackTrace) =>
              reportError(e, stackTrace),
        );
  }

  void _stopWatching() {
    unawaited(_watchSub?.cancel());
    _watchSub = null;
  }

  /// Resolves the initial authentication state (splash screen).
  Future<void> checkAuthentication() async {
    try {
      _apply(await _facade.loadAccount());
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      _apply(const SignedOut());
    }
  }

  Future<void> signOut() async {
    _stopWatching();
    await _facade.signOut();
    _apply(const SignedOut());
  }

  /// Files an account deletion request; the user is signed out of the app
  /// UI (the Firebase session is kept, as before the refactor).
  Future<void> initiateDelete() async {
    final user = _session.currentUser;
    try {
      if (user == null) throw StateError('not signed in');
      await _facade.initiateDelete(user.id);
      if (!isClosed) {
        emit(const AuthenticationState(status: AuthStatus.unauthenticated));
      }
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      if (!isClosed) {
        emit(AuthenticationState(
          status: state.status,
          user: state.user,
          errorMessage: 'Unable to initiate account deletion',
          errorId: nextEffectId(),
        ));
      }
    }
  }

  @override
  Future<void> close() async {
    _stopWatching();
    await _sessionSub.cancel();
    await _accountSub.cancel();
    return super.close();
  }
}
