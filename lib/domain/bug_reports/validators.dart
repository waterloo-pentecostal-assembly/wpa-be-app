import '../common/exceptions.dart';
import 'rules.dart';

/// Returns [description] trimmed, or throws [ValueObjectException] when it
/// is longer than [kMaxBugReportDescription]. (An empty description is not
/// an error, just not ready to send.)
String validateBugReportDescription(String description) {
  final trimmed = description.trim();
  if (trimmed.length <= kMaxBugReportDescription) return trimmed;
  throw const ValueObjectException(
    code: ValueObjectExceptionCode.tooLong,
    message: '$kMaxBugReportDescription character limit exceeded',
  );
}
