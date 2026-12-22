import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/exceptions.dart';
import '../../domain/authentication/interfaces.dart';
import '../../domain/authentication/value_objects.dart';
import '../../domain/common/exceptions.dart';
import '../../services/firebase_messaging_service.dart';
import '../../services/firebase_storage_service.dart';
import '../common/firestore_data.dart';
import '../session/app_session.dart';
import 'user_document.dart';

/// Calls a Cloud Function and returns its result data.
typedef CallAuthFunction = Future<Object?> Function(
  String name,
  Map<String, dynamic> data,
);

/// Cloud Functions of email sign-in (wpa-be-firebase `auth/signInCode.js`).
abstract final class AuthFunctions {
  static const sendSignInCode = 'sendSignInCode';
  static const verifySignInCode = 'verifySignInCode';
  static const sendEmailChangeCode = 'sendEmailChangeCode';
  static const confirmEmailChange = 'confirmEmailChange';
}

/// [IAuthenticationFacade] on Firebase Auth, Firestore and the sign-in code
/// Cloud Functions: a correct code returns a custom token, which signs in to
/// Firebase Auth as usual.
class FirebaseAuthenticationFacade implements IAuthenticationFacade {
  FirebaseAuthenticationFacade(
    this._firebaseAuth,
    this._firestore,
    this._firebaseStorageService,
    this._firebaseMessagingService,
    this._session, {
    required CallAuthFunction callFunction,
  }) : _callFunction = callFunction;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final FirebaseStorageService _firebaseStorageService;
  final FirebaseMessagingService _firebaseMessagingService;
  final AppSession _session;
  final CallAuthFunction _callFunction;
  final _accountChanges = StreamController<AccountStatus>.broadcast();

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Stream<AccountStatus> get accountChanges => _accountChanges.stream;

  AccountStatus _publish(AccountStatus status) {
    _accountChanges.add(status);
    return status;
  }

  @override
  Future<AccountStatus> loadAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return _publish(const SignedOut());
    final snapshot = await _users.doc(user.uid).get();
    return _publish(await _statusOf(user, snapshot));
  }

  @override
  Stream<AccountStatus> watchAccount() {
    final user = _firebaseAuth.currentUser;
    if (user == null) return Stream.value(const SignedOut());
    return _users
        .doc(user.uid)
        .snapshots()
        .asyncMap((snapshot) => _statusOf(user, snapshot));
  }

  /// An approved user is published to the session.
  Future<AccountStatus> _statusOf(User user, DocumentSnapshot snapshot) async {
    if (snapshot.data() == null) {
      return ProfileMissing(id: user.uid, email: user.email ?? '');
    }
    final data = dataOf(snapshot);
    if (!data.optional('is_verified', false)) {
      return AwaitingApproval(PendingAccount(
        id: user.uid,
        firstName: data.optional('first_name', ''),
        lastName: data.optional('last_name', ''),
        email: data.optional('email', user.email ?? ''),
      ));
    }
    final domainUser = await parseUser(snapshot, _firebaseStorageService);
    _session.update(domainUser);
    return Approved(domainUser);
  }

  @override
  Future<void> sendSignInCode(EmailAddress email) =>
      _call(AuthFunctions.sendSignInCode, {'email': email.value});

  @override
  Future<AccountStatus> verifySignInCode({
    required EmailAddress email,
    required SignInCode code,
  }) async {
    final result = await _call(
      AuthFunctions.verifySignInCode,
      {'email': email.value, 'code': code.value},
    );
    final token = result is Map ? result['token'] : null;
    if (token is! String) {
      throw const ApplicationException.unknown('verifySignInCode: no token');
    }
    try {
      await _firebaseAuth.signInWithCustomToken(token);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-disabled') throw _disabled;
      throw ApplicationException.unknown(e);
    }
    return loadAccount();
  }

  @override
  Future<AccountStatus> completeProfile({
    required Name firstName,
    required Name lastName,
  }) async {
    final user = _requireUser();
    await _users.doc(user.uid).set(newUserDocument(
          firstName: firstName.value,
          lastName: lastName.value,
          email: user.email ?? '',
        ));
    await _users
        .doc(user.uid)
        .collection('notification_settings')
        .add(defaultNotificationSettings());
    return loadAccount();
  }

  @override
  Future<void> sendEmailChangeCode(EmailAddress newEmail) =>
      _call(AuthFunctions.sendEmailChangeCode, {'newEmail': newEmail.value});

  @override
  Future<AccountStatus> confirmEmailChange({
    required EmailAddress newEmail,
    required SignInCode code,
  }) async {
    await _call(
      AuthFunctions.confirmEmailChange,
      {'newEmail': newEmail.value, 'code': code.value},
    );
    // Pick up the new email in the account and its ID token.
    final user = _requireUser();
    await user.reload();
    await user.getIdToken(true);
    return loadAccount();
  }

  User _requireUser() {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthenticationException(
        code: AuthenticationExceptionCode.notAuthenticated,
        message: 'Please sign in again.',
      );
    }
    return user;
  }

  static const _disabled = AuthenticationException(
    code: AuthenticationExceptionCode.userDisabled,
    message: 'This account is disabled. Please contact the church office.',
  );

  /// Calls [name], turning the functions' expected errors into
  /// [AuthenticationException]s with their (user-facing) messages.
  Future<Object?> _call(String name, Map<String, dynamic> data) async {
    try {
      return await _callFunction(name, data);
    } on FirebaseFunctionsException catch (e) {
      throw _mapFunctionError(e);
    }
  }

  static Object _mapFunctionError(FirebaseFunctionsException e) {
    final message = e.message ?? '';
    AuthenticationException error(AuthenticationExceptionCode code,
            [Object? details]) =>
        AuthenticationException(code: code, message: message, details: details);
    return switch (e.code) {
      'invalid-argument' when e.details is Map => error(
          AuthenticationExceptionCode.codeIncorrect,
          (e.details as Map)['attemptsLeft']),
      'not-found' => error(AuthenticationExceptionCode.codeExpired),
      'resource-exhausted' => error(AuthenticationExceptionCode.tooManyCodes),
      'unavailable' => error(AuthenticationExceptionCode.emailNotSent),
      'permission-denied' => error(AuthenticationExceptionCode.userDisabled),
      'already-exists' => error(AuthenticationExceptionCode.emailInUse),
      'failed-precondition' when message.contains('already your email') =>
        error(AuthenticationExceptionCode.sameEmail),
      'failed-precondition' =>
        error(AuthenticationExceptionCode.updateRequired),
      'unauthenticated' => error(AuthenticationExceptionCode.notAuthenticated),
      _ => ApplicationException.unknown(e),
    };
  }

  @override
  Future<void> signOut() async {
    try {
      final uid = _firebaseAuth.currentUser?.uid;
      final token = await _firebaseMessagingService.getToken();
      if (uid != null && token != null) {
        await _users.doc(uid).collection('devices').doc(token).delete();
      }
    } catch (e, stackTrace) {
      // Removing the device token is best-effort; signing out must still
      // happen even if it fails (e.g. offline).
      reportError(e, stackTrace);
    }
    _session.clear();
    await _firebaseAuth.signOut();
    _publish(const SignedOut());
  }

  /// Registers this device's FCM token. Without a token (simulator,
  /// notifications denied) there is nothing to register.
  @override
  Future<void> addDeviceToken(String userId) async {
    final deviceToken = await _firebaseMessagingService.getToken();
    if (deviceToken == null) return;
    final platform = _firebaseMessagingService.getPlatform();
    await _users.doc(userId).collection('devices').doc(deviceToken).set({
      'token': deviceToken,
      'created_at': Timestamp.now(),
      'platform': platform,
    });
  }

  @override
  Future<bool> deviceTokenExists(String userId) async {
    final deviceToken = await _firebaseMessagingService.getToken();
    if (deviceToken == null) return false;
    final doc =
        await _users.doc(userId).collection('devices').doc(deviceToken).get();
    return doc.data() != null;
  }

  @override
  Future<void> initiateDelete(String userId) async {
    await _firestore.collection('account_deletion_requests').doc().set({
      'account_disabled': false,
      'user_data_deleted': false,
      'user_id': userId,
      'request_date': Timestamp.now(),
    });
    _session.clear();
  }
}
