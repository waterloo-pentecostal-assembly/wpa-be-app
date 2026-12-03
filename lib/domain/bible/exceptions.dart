import '../common/exceptions.dart';

enum BibleExceptionCode {
  /// The passage couldn't be loaded (network, server, auth, bad response).
  /// Worth retrying.
  passageUnavailable,

  /// The version doesn't contain the passage (the API answered 404), e.g. a
  /// book or verse it doesn't include. Final: retrying won't help.
  passageNotFound,
  versionsUnavailable,
}

/// Shown when a version doesn't contain the requested scripture.
const kPassageNotFoundMessage =
    "This scripture doesn't exist in this Bible version";

/// Whether [error] means the version doesn't contain the passage.
bool isPassageNotFound(Object error) =>
    error is BibleException && error.code == BibleExceptionCode.passageNotFound;

class BibleException extends BaseApplicationException<BibleExceptionCode> {
  const BibleException({
    required super.code,
    required super.message,
    super.details,
  });
}
