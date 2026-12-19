/// A failure whose [message] can be shown to the user as is.
class ServiceException implements Exception {
  const ServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
