import '../common/exceptions.dart';

enum FeaturedContentExceptionCode {
  notFound,
}

class FeaturedContentException
    extends BaseApplicationException<FeaturedContentExceptionCode> {
  const FeaturedContentException({
    required super.code,
    required super.message,
    super.details,
  });
}
