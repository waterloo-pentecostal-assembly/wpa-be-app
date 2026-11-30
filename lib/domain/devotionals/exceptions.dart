import '../common/exceptions.dart';

enum DevotionalsExceptionCode {
  notFound,
}

class DevotionalsException
    extends BaseApplicationException<DevotionalsExceptionCode> {
  const DevotionalsException({
    required super.code,
    required super.message,
    super.details,
  });
}
