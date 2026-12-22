import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/value_objects.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSession session;
  late FakeAuthenticationFacade facade;
  final user = buildUser(isAdmin: true);

  setUp(() {
    session = FakeSession();
    facade = FakeAuthenticationFacade(session: session, user: user);
  });

  tearDown(() => session.dispose());

  test('starts unknown', () {
    final cubit = AuthenticationCubit(facade, session);
    expect(cubit.state.status, AuthStatus.unknown);
    expect(cubit.state.isAdmin, isFalse);
    cubit.close();
  });

  group('session-driven status', () {
    blocTest<AuthenticationCubit, AuthenticationState>(
      'becomes authenticated when the session gets a user',
      build: () => AuthenticationCubit(facade, session),
      act: (_) => session.user = user,
      expect: () => [
        AuthenticationState(status: AuthStatus.authenticated, user: user),
      ],
      verify: (c) => expect(c.state.isAdmin, isTrue),
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'becomes unauthenticated when the session is cleared',
      build: () => AuthenticationCubit(facade, session),
      act: (_) {
        session.user = user;
        session.user = null;
      },
      expect: () => [
        AuthenticationState(status: AuthStatus.authenticated, user: user),
        const AuthenticationState(status: AuthStatus.unauthenticated),
      ],
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'does not re-emit when already unauthenticated',
      build: () => AuthenticationCubit(facade, session),
      seed: () => const AuthenticationState(status: AuthStatus.unauthenticated),
      act: (_) => session.user = null,
      expect: () => <AuthenticationState>[],
    );

    test('stops listening to the session once closed', () async {
      final cubit = AuthenticationCubit(facade, session);
      await cubit.close();
      expect(() => session.user = user, returnsNormally);
      expect(cubit.state.status, AuthStatus.unknown);
    });
  });

  group('checkAuthentication', () {
    blocTest<AuthenticationCubit, AuthenticationState>(
      'authenticated when the facade returns the signed-in user',
      build: () => AuthenticationCubit(facade, session),
      act: (c) => c.checkAuthentication(),
      expect: () => [
        AuthenticationState(status: AuthStatus.authenticated, user: user),
      ],
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'unauthenticated when the facade throws (e.g. offline)',
      build: () {
        facade.failOn('loadAccount');
        return AuthenticationCubit(facade, session);
      },
      act: (c) => c.checkAuthentication(),
      expect: () => [
        const AuthenticationState(status: AuthStatus.unauthenticated),
      ],
    );
  });

  blocTest<AuthenticationCubit, AuthenticationState>(
    'signOut signs out through the facade and becomes unauthenticated',
    build: () {
      session.user = user;
      return AuthenticationCubit(facade, session);
    },
    seed: () =>
        AuthenticationState(status: AuthStatus.authenticated, user: user),
    act: (c) => c.signOut(),
    expect: () => [
      const AuthenticationState(status: AuthStatus.unauthenticated),
    ],
    verify: (_) {
      expect(facade.calls, contains('signOut'));
      expect(session.currentUser, isNull);
    },
  );

  group('initiateDelete', () {
    blocTest<AuthenticationCubit, AuthenticationState>(
      'files the deletion for the current user and signs out of the UI',
      build: () {
        session.user = user;
        return AuthenticationCubit(facade, session);
      },
      seed: () =>
          AuthenticationState(status: AuthStatus.authenticated, user: user),
      act: (c) => c.initiateDelete(),
      expect: () => [
        const AuthenticationState(status: AuthStatus.unauthenticated),
      ],
      verify: (_) => expect(facade.lastDeletedUserId, user.id),
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'keeps the user signed in and reports an error when the facade fails',
      build: () {
        session.user = user;
        facade.failOn('initiateDelete');
        return AuthenticationCubit(facade, session);
      },
      seed: () =>
          AuthenticationState(status: AuthStatus.authenticated, user: user),
      act: (c) => c.initiateDelete(),
      expect: () => [
        isA<AuthenticationState>()
            .having((s) => s.status, 'status', AuthStatus.authenticated)
            .having((s) => s.user, 'user', user)
            .having((s) => s.errorMessage, 'errorMessage',
                'Unable to initiate account deletion')
            .having((s) => s.errorId, 'errorId', greaterThan(0)),
      ],
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'reports an error without calling the facade when signed out',
      build: () => AuthenticationCubit(facade, session),
      act: (c) => c.initiateDelete(),
      expect: () => [
        isA<AuthenticationState>()
            .having((s) => s.status, 'status', AuthStatus.unknown)
            .having((s) => s.errorMessage, 'errorMessage',
                'Unable to initiate account deletion'),
      ],
      verify: (_) => expect(facade.calls, isNot(contains('initiateDelete'))),
    );

    test('each failure gets a distinct errorId', () async {
      session.user = user;
      facade.failOn('initiateDelete');
      final cubit = AuthenticationCubit(facade, session);
      await cubit.initiateDelete();
      final first = cubit.state.errorId;
      await cubit.initiateDelete();
      expect(cubit.state.errorId, isNot(first));
      await cubit.close();
    });
  });

  group('accounts not in the app yet', () {
    const pending = PendingAccount(
      id: 'u-2',
      firstName: 'Sam',
      lastName: 'Lee',
      email: 'sam@example.com',
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'a new account needs a profile',
      build: () {
        facade.status =
            const ProfileMissing(id: 'u-2', email: 'sam@example.com');
        return AuthenticationCubit(facade, session);
      },
      act: (c) => c.checkAuthentication(),
      expect: () => [
        const AuthenticationState(
          status: AuthStatus.needsProfile,
          email: 'sam@example.com',
        ),
      ],
      verify: (c) {
        expect(c.state.isWaiting, isTrue);
        expect(c.state.signedInEmail, 'sam@example.com');
        expect(facade.calls, isNot(contains('watchAccount')));
      },
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'waiting for approval watches the profile and lets them in once '
      'approved',
      build: () {
        facade.status = const AwaitingApproval(pending);
        return AuthenticationCubit(facade, session);
      },
      act: (c) async {
        await c.checkAuthentication();
        facade.watch(Approved(user));
        await pumpEventQueue();
      },
      expect: () => [
        const AuthenticationState(
          status: AuthStatus.awaitingApproval,
          pending: pending,
        ),
        AuthenticationState(status: AuthStatus.authenticated, user: user),
      ],
      verify: (c) {
        expect(facade.calls, contains('watchAccount'));
        expect(session.currentUser, user);
      },
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'a profile deleted while waiting means not approved',
      build: () {
        facade.status = const AwaitingApproval(pending);
        return AuthenticationCubit(facade, session);
      },
      act: (c) async {
        await c.checkAuthentication();
        facade.watch(const ProfileMissing(id: 'u-2', email: 'sam@example.com'));
        await pumpEventQueue();
      },
      skip: 1,
      expect: () => [
        const AuthenticationState(
          status: AuthStatus.notApproved,
          email: 'sam@example.com',
        ),
      ],
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'finishing the profile (published by the facade) starts the wait',
      build: () {
        facade.status =
            const ProfileMissing(id: 'u-2', email: 'sam@example.com');
        return AuthenticationCubit(facade, session);
      },
      act: (c) async {
        await c.checkAuthentication();
        await facade.completeProfile(
            firstName: Name('Sam'), lastName: Name('Lee'));
        await pumpEventQueue();
      },
      skip: 1,
      expect: () => [
        isA<AuthenticationState>()
            .having((s) => s.status, 'status', AuthStatus.awaitingApproval)
            .having((s) => s.pending?.firstName, 'firstName', 'Sam'),
      ],
    );

    blocTest<AuthenticationCubit, AuthenticationState>(
      'signing out while waiting goes back to sign-in and stops watching',
      build: () {
        facade.status = const AwaitingApproval(pending);
        return AuthenticationCubit(facade, session);
      },
      act: (c) async {
        await c.checkAuthentication();
        await c.signOut();
        // A late snapshot after signing out is ignored.
        facade.watchController.add(Approved(user));
        await pumpEventQueue();
      },
      skip: 1,
      expect: () => [
        const AuthenticationState(status: AuthStatus.unauthenticated),
      ],
    );
  });
}
