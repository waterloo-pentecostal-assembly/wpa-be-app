import '../../domain/authentication/exceptions.dart';
import '../../domain/common/exceptions.dart';

/// Validates value objects in the domain and returns '' or the error message.
String validationError(void Function() validate) {
  try {
    validate();
    return '';
  } on ValueObjectException catch (e) {
    return e.message;
  } catch (e, stackTrace) {
    reportError(e, stackTrace);
    return kUnknownErrorMessage;
  }
}

/// The message for a failed sign-in step. Expected outcomes (a wrong code,
/// too many codes) carry the server's message and aren't reported as errors.
String authErrorMessage(Object error, StackTrace stackTrace) {
  if (error is AuthenticationException && error.message.isNotEmpty) {
    if (error.code == AuthenticationExceptionCode.codeIncorrect) {
      final left = error.details;
      if (left is int && left > 0) {
        return '${error.message} $left ${left == 1 ? 'try' : 'tries'} left.';
      }
    }
    return error.message;
  }
  return userMessageFor(error, stackTrace: stackTrace);
}
