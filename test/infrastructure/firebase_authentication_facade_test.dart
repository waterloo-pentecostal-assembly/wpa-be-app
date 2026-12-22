import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/exceptions.dart';
import 'package:wpa_app/domain/authentication/value_objects.dart';
import 'package:wpa_app/domain/common/exceptions.dart';
import 'package:wpa_app/infrastructure/authentication/firebase_authentication_facade.dart';
import 'package:wpa_app/infrastructure/session/app_session.dart';
import 'package:wpa_app/services/firebase_messaging_service.dart';

import '_support/fakes.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockUserCredential extends Mock implements UserCredential {}

class MockFirebaseMessagingService extends Mock
    implements FirebaseMessagingService {}

final email = EmailAddress('jane@example.com');
final code = SignInCode('123456');

Matcher throwsAuth(AuthenticationExceptionCode code) =>
    throwsA(isA<AuthenticationException>().having((e) => e.code, 'code', code));

final throwsUnknown = throwsA(isA<ApplicationException>()
    .having((e) => e.code, 'code', ApplicationExceptionCode.unknown));

/// `users/{uid}` as written at registration and later verified by an admin.
Map<String, dynamic> userDoc({bool isVerified = true}) => {
      'first_name': 'Jane',
      'last_name': 'Doe',
      'email': 'jane@example.com',
      'reports': 2,
      'is_verified': isVerified,
      'is_admin': true,
      'thumbnail': 'gs://bucket/t.jpg',
      'profile_photo': 'gs://bucket/p.jpg',
    };

void main() {
  late MockFirebaseAuth auth;
  late MockUser user;
  late FakeFirebaseFirestore firestore;
  late MockFirebaseMessagingService messaging;
  late AppSession session;
  late _FakeFunctions functions;
  late FirebaseAuthenticationFacade facade;

  FirebaseAuthenticationFacade buildFacade(FirebaseFirestore db) =>
      FirebaseAuthenticationFacade(
        auth,
        db,
        createStorageMock(),
        messaging,
        session,
        callFunction: functions.call,
      );

  setUp(() {
    auth = MockFirebaseAuth();
    user = MockUser();
    firestore = FakeFirebaseFirestore();
    messaging = MockFirebaseMessagingService();
    session = AppSession();
    functions = _FakeFunctions();
    facade = buildFacade(firestore);

    when(() => user.uid).thenReturn('uid-1');
    when(() => user.email).thenReturn('jane@example.com');
    when(() => user.reload()).thenAnswer((_) async {});
    when(() => user.getIdToken(true)).thenAnswer((_) async => 'id-token');
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    when(() => messaging.getPlatform()).thenReturn('ios');
  });

  DocumentReference<Map<String, dynamic>> profile() =>
      firestore.collection('users').doc('uid-1');

  final expectedUser = LocalUser(
    id: 'uid-1',
    firstName: 'Jane',
    lastName: 'Doe',
    email: 'jane@example.com',
    reports: 2,
    thumbnailUrl: downloadUrlFor('gs://bucket/t.jpg'),
    thumbnail: 'gs://bucket/t.jpg',
    profilePhotoUrl: downloadUrlFor('gs://bucket/p.jpg'),
    profilePhoto: 'gs://bucket/p.jpg',
    isAdmin: true,
    isVerified: true,
  );

  group('loadAccount', () {
    test('signed out', () async {
      when(() => auth.currentUser).thenReturn(null);
      expect(await facade.loadAccount(), const SignedOut());
    });

    test('no profile yet', () async {
      when(() => auth.currentUser).thenReturn(user);
      expect(await facade.loadAccount(),
          const ProfileMissing(id: 'uid-1', email: 'jane@example.com'));
      expect(session.currentUser, isNull);
    });

    test('waiting for approval is not published to the session', () async {
      when(() => auth.currentUser).thenReturn(user);
      await profile().set(userDoc(isVerified: false));
      expect(
        await facade.loadAccount(),
        const AwaitingApproval(PendingAccount(
          id: 'uid-1',
          firstName: 'Jane',
          lastName: 'Doe',
          email: 'jane@example.com',
        )),
      );
      expect(session.currentUser, isNull);
    });

    test('approved: loads users/{uid} and publishes it', () async {
      when(() => auth.currentUser).thenReturn(user);
      await profile().set(userDoc());
      final published = facade.accountChanges.first;

      expect(await facade.loadAccount(), Approved(expectedUser));
      expect(session.currentUser, expectedUser);
      expect(await published, Approved(expectedUser));
    });

    test('a Firestore failure is rethrown unchanged', () async {
      final db = MockFirebaseFirestore();
      final users = MockCollectionReference();
      final doc = MockDocumentReference();
      when(() => auth.currentUser).thenReturn(user);
      when(() => db.collection('users')).thenReturn(users);
      when(() => users.doc('uid-1')).thenReturn(doc);
      when(() => doc.get()).thenThrow(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
      await expectLater(
        buildFacade(db).loadAccount(),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  test('watchAccount follows approval and rejection', () async {
    when(() => auth.currentUser).thenReturn(user);
    await profile().set(userDoc(isVerified: false));
    final statuses = <AccountStatus>[];
    final sub = facade.watchAccount().listen(statuses.add);
    await pumpEventQueue();
    await profile().update({'is_verified': true});
    await pumpEventQueue();
    await profile().delete();
    await pumpEventQueue();
    await sub.cancel();

    expect(statuses.map((s) => s.runtimeType),
        [AwaitingApproval, Approved, ProfileMissing]);
    expect(session.currentUser, expectedUser);
  });

  group('sign-in codes', () {
    test('sendSignInCode calls the function with the email', () async {
      await facade.sendSignInCode(email);
      expect(functions.calls.single.$1, 'sendSignInCode');
      expect(functions.calls.single.$2, {'email': 'jane@example.com'});
    });

    test('verifySignInCode signs in with the custom token', () async {
      functions.results['verifySignInCode'] = {
        'token': 'custom-token',
        'isNewAccount': true,
      };
      when(() => auth.signInWithCustomToken('custom-token'))
          .thenAnswer((_) async => MockUserCredential());
      when(() => auth.currentUser).thenReturn(user);

      final status = await facade.verifySignInCode(email: email, code: code);

      expect(functions.calls.single.$1, 'verifySignInCode');
      expect(functions.calls.single.$2,
          {'email': 'jane@example.com', 'code': '123456'});
      verify(() => auth.signInWithCustomToken('custom-token')).called(1);
      expect(
          status, const ProfileMissing(id: 'uid-1', email: 'jane@example.com'));
    });

    test('a missing token is an unknown error', () async {
      functions.results['verifySignInCode'] = {'isNewAccount': false};
      await expectLater(
        facade.verifySignInCode(email: email, code: code),
        throwsUnknown,
      );
    });

    const mapped = {
      'not-found': AuthenticationExceptionCode.codeExpired,
      'resource-exhausted': AuthenticationExceptionCode.tooManyCodes,
      'unavailable': AuthenticationExceptionCode.emailNotSent,
      'permission-denied': AuthenticationExceptionCode.userDisabled,
      'already-exists': AuthenticationExceptionCode.emailInUse,
      'failed-precondition': AuthenticationExceptionCode.updateRequired,
      'unauthenticated': AuthenticationExceptionCode.notAuthenticated,
    };
    mapped.forEach((functionsCode, domainCode) {
      test('$functionsCode -> ${domainCode.name}, with the server message',
          () async {
        functions.error = FirebaseFunctionsException(
            code: functionsCode, message: 'Server says no.');
        await expectLater(
          facade.sendSignInCode(email),
          throwsA(isA<AuthenticationException>()
              .having((e) => e.code, 'code', domainCode)
              .having((e) => e.message, 'message', 'Server says no.')),
        );
      });
    });

    test('a wrong code carries the attempts left', () async {
      functions.error = FirebaseFunctionsException(
        code: 'invalid-argument',
        message: "That code isn't right.",
        details: {'attemptsLeft': 2},
      );
      await expectLater(
        facade.verifySignInCode(email: email, code: code),
        throwsA(isA<AuthenticationException>()
            .having((e) => e.code, 'code',
                AuthenticationExceptionCode.codeIncorrect)
            .having((e) => e.details, 'details', 2)),
      );
    });

    test('the same email is its own error', () async {
      functions.error = FirebaseFunctionsException(
          code: 'failed-precondition', message: "That's already your email.");
      await expectLater(
        facade.sendEmailChangeCode(EmailAddress('jane@example.com')),
        throwsAuth(AuthenticationExceptionCode.sameEmail),
      );
    });

    test('other function errors are unknown', () async {
      functions.error =
          FirebaseFunctionsException(code: 'internal', message: 'x');
      await expectLater(facade.sendSignInCode(email), throwsUnknown);
    });
  });

  test('completeProfile writes the exact profile and settings', () async {
    when(() => auth.currentUser).thenReturn(user);

    final status = await facade.completeProfile(
      firstName: Name('Jane'),
      lastName: Name('Doe'),
    );

    expect((await profile().get()).data(), {
      'first_name': 'Jane',
      'last_name': 'Doe',
      'email': 'jane@example.com',
      'reports': 0,
      'is_verified': false,
      'is_admin': false,
    });
    final settings = await profile().collection('notification_settings').get();
    expect(settings.docs.single.data()['daily_engagement_reminder'], isTrue);
    expect(status, isA<AwaitingApproval>());
  });

  test('confirmEmailChange refreshes the account and reloads it', () async {
    when(() => auth.currentUser).thenReturn(user);
    await profile().set(userDoc());

    final status = await facade.confirmEmailChange(
        newEmail: EmailAddress('new@example.com'), code: code);

    expect(functions.calls.single.$1, 'confirmEmailChange');
    expect(functions.calls.single.$2,
        {'newEmail': 'new@example.com', 'code': '123456'});
    verify(() => user.reload()).called(1);
    verify(() => user.getIdToken(true)).called(1);
    expect(status, isA<Approved>());
  });

  group('account', () {
    test('initiateDelete writes the exact deletion request', () async {
      session.update(testUser);

      await facade.initiateDelete('uid-1');

      final requests =
          await firestore.collection('account_deletion_requests').get();
      final data = requests.docs.single.data();
      expect(without(data, ['request_date']), {
        'account_disabled': false,
        'user_data_deleted': false,
        'user_id': 'uid-1',
      });
      expect(data['request_date'], isA<Timestamp>());
      expect(session.currentUser, isNull);
    });
  });

  group('devices', () {
    DocumentReference<Map<String, dynamic>> deviceDoc() => firestore
        .collection('users')
        .doc('uid-1')
        .collection('devices')
        .doc('token-1');

    test('addDeviceToken writes the exact device document', () async {
      expect(await facade.deviceTokenExists('uid-1'), isFalse);

      await facade.addDeviceToken('uid-1');

      final data = (await deviceDoc().get()).data();
      expect(without(data, ['created_at']), {
        'token': 'token-1',
        'platform': 'ios',
      });
      expect(data!['created_at'], isA<Timestamp>());
      expect(await facade.deviceTokenExists('uid-1'), isTrue);
    });

    test('without an FCM token nothing is registered', () async {
      when(() => messaging.getToken()).thenAnswer((_) async => null);

      expect(await facade.deviceTokenExists('uid-1'), isFalse);
      await facade.addDeviceToken('uid-1');

      final devices = await firestore
          .collection('users')
          .doc('uid-1')
          .collection('devices')
          .get();
      expect(devices.docs, isEmpty);
    });

    test('a profile photo that cannot be resolved does not block sign-in',
        () async {
      final storage = createStorageMock();
      when(() => storage.tryGetDownloadUrl(any()))
          .thenAnswer((_) async => null);
      facade = FirebaseAuthenticationFacade(
          auth, firestore, storage, messaging, session,
          callFunction: functions.call);
      await firestore.collection('users').doc('uid-1').set(userDoc());
      when(() => auth.currentUser).thenReturn(user);

      final signedIn = (await facade.loadAccount() as Approved).user;

      expect(signedIn.profilePhoto, 'gs://bucket/p.jpg');
      expect(signedIn.profilePhotoUrl, isNull);
      expect(session.currentUser, signedIn);
    });

    test('signOut removes the device token and clears the session', () async {
      session.update(testUser);
      await deviceDoc().set({'token': 'token-1'});
      when(() => auth.currentUser).thenReturn(user);
      when(() => auth.signOut()).thenAnswer((_) async {});

      final published = facade.accountChanges.first;
      await facade.signOut();

      expect(await published, const SignedOut());
      expect((await deviceDoc().get()).exists, isFalse);
      expect(session.currentUser, isNull);
      verify(() => auth.signOut()).called(1);
    });
  });
}

/// Records callable calls; returns [results] by name or throws [error].
class _FakeFunctions {
  final calls = <(String, Map<String, dynamic>)>[];
  final results = <String, Object?>{};
  Object? error;

  Future<Object?> call(String name, Map<String, dynamic> data) async {
    calls.add((name, data));
    final e = error;
    if (e != null) throw e;
    return results[name];
  }
}
