import '../common/value_objects.dart';
import 'validators.dart';

class EmailAddress extends ValueObject<String> {
  factory EmailAddress(String emailAddress) =>
      EmailAddress._(validateEmailAddress(emailAddress.trim()));

  const EmailAddress._(this.value);

  @override
  final String value;
}

/// The 6-digit code emailed to sign in or confirm a new email address.
class SignInCode extends ValueObject<String> {
  factory SignInCode(String code) =>
      SignInCode._(validateSignInCode(code.replaceAll(RegExp(r'\s'), '')));

  const SignInCode._(this.value);

  @override
  final String value;
}

class Name extends ValueObject<String> {
  factory Name(String name) => Name._(validateName(name.trim()));

  const Name._(this.value);

  @override
  final String value;
}
