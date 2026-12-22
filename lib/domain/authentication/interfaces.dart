import 'entities.dart';
import 'value_objects.dart';

/// Signing in with an emailed code (no passwords), the account's status
/// (waiting for approval or approved), and the device's push token.
abstract class IAuthenticationFacade {
  Future<bool> deviceTokenExists(String userId);

  Future<void> addDeviceToken(String userId);

  /// Every account status the facade resolves (sign-in, finishing a
  /// profile, an email change, [loadAccount]). An [Approved] account is also
  /// published to the session.
  Stream<AccountStatus> get accountChanges;

  /// Where the signed-in account stands, from `users/{uid}`.
  Future<AccountStatus> loadAccount();

  /// Follows the signed-in account's `users/{uid}`, e.g. while waiting for
  /// approval: emits [Approved] once an admin approves, [ProfileMissing] if
  /// the profile is deleted (sign-up rejected).
  Stream<AccountStatus> watchAccount();

  /// Emails a sign-in code to [email] (an account is created on first
  /// sign-in). Throws [AuthenticationException] (too many codes, not sent).
  Future<void> sendSignInCode(EmailAddress email);

  /// Signs in with the code sent to [email]. A new person gets
  /// [ProfileMissing]. Throws [AuthenticationException] (wrong or expired
  /// code, disabled account).
  Future<AccountStatus> verifySignInCode({
    required EmailAddress email,
    required SignInCode code,
  });

  /// Creates the signed-in account's profile ([ProfileMissing]); returns
  /// [AwaitingApproval].
  Future<AccountStatus> completeProfile({
    required Name firstName,
    required Name lastName,
  });

  /// Emails a code to [newEmail] to confirm it. Throws
  /// [AuthenticationException] (in use, the same email, too many codes).
  Future<void> sendEmailChangeCode(EmailAddress newEmail);

  /// Changes the account's email (sign-in and profile) to [newEmail].
  Future<AccountStatus> confirmEmailChange({
    required EmailAddress newEmail,
    required SignInCode code,
  });

  /// Signs out and clears the session.
  Future<void> signOut();

  /// Files an account deletion request and clears the session.
  Future<void> initiateDelete(String userId);
}
