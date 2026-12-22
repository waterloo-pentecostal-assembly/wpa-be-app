import '../common/exceptions.dart';
import 'rules.dart';

String validateEmailAddress(String emailAddress) {
  if (RegExp(kEmailRegex).hasMatch(emailAddress)) return emailAddress;
  throw const ValueObjectException(message: 'Enter a valid email address.');
}

String validateSignInCode(String code) {
  if (RegExp(r'^\d{6}$').hasMatch(code)) return code;
  throw const ValueObjectException(message: 'Enter the 6-digit code.');
}

String validateName(String name) {
  if (name.isNotEmpty) return name;
  throw const ValueObjectException(message: 'Enter your name.');
}
