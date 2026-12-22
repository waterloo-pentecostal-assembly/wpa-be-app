import '../common/exceptions.dart';

enum AuthenticationExceptionCode {
  notAuthenticated,
  userCollectionNotFound,
  userDisabled,
  userNotVerified,

  /// The code is wrong; `details` is the attempts left (int).
  codeIncorrect,

  /// The code expired, was used, or ran out of attempts.
  codeExpired,
  tooManyCodes,
  emailNotSent,
  emailInUse,
  sameEmail,

  /// The server wants a genuine, up-to-date app (App Check).
  updateRequired,
}

class AuthenticationException
    extends BaseApplicationException<AuthenticationExceptionCode> {
  const AuthenticationException({
    required super.code,
    required super.message,
    super.details,
  });
}
