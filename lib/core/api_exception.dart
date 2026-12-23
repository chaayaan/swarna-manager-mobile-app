/// Error raised for every failed API call.
class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;
  final List<String> errors;

  /// Seconds to wait before retrying: body `retry_after`, else the
  /// `Retry-After` header (OTP 429 / 503 answers).
  final int? retryAfter;

  const ApiException(
    this.message, {
    this.code = 'ERROR',
    this.statusCode,
    this.errors = const [],
    this.retryAfter,
  });

  static const String networkMessage =
      'No internet connection / server not reachable';

  factory ApiException.network() =>
      const ApiException(networkMessage, code: 'NETWORK');

  bool get isUnauthenticated => code == 'UNAUTHENTICATED';
  bool get isShopRequired => code == 'SHOP_REQUIRED';
  bool get isValidation => code == 'VALIDATION';
  bool get isNetwork => code == 'NETWORK';

  /// Message plus validation errors, one per line.
  String get fullMessage {
    if (errors.isEmpty) return message;
    if (errors.length == 1 && errors.first == message) return message;
    return '$message\n• ${errors.join('\n• ')}';
  }

  @override
  String toString() => fullMessage;
}
