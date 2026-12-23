import 'api_exception.dart';

/// Parsed success envelope: `{ success, message, data }`.
class ApiResponse {
  final bool success;
  final String message;
  final dynamic data;

  const ApiResponse({required this.success, required this.message, this.data});

  /// Parses a decoded response body. Throws [ApiException] when the envelope
  /// says `success: false` or the body is not an envelope at all.
  factory ApiResponse.parse(dynamic body, {int? statusCode}) {
    if (body is! Map) {
      throw ApiException(
        'Unexpected response from server',
        code: 'BAD_RESPONSE',
        statusCode: statusCode,
      );
    }
    final map = Map<String, dynamic>.from(body);
    final success = map['success'] == true;
    final message = J.str(map['message']);
    if (!success) {
      throw errorFromBody(map, statusCode: statusCode);
    }
    return ApiResponse(success: true, message: message, data: map['data']);
  }

  /// `data` as a map (empty map when null).
  Map<String, dynamic> get map => J.map(data);

  /// Builds an [ApiException] from an error envelope.
  /// [retryAfter] is the `Retry-After` header, used when the body has none.
  static ApiException errorFromBody(dynamic body, {int? statusCode, int? retryAfter}) {
    if (body is Map) {
      final m = Map<String, dynamic>.from(body);
      final errors = <String>[];
      final raw = m['errors'];
      if (raw is List) {
        errors.addAll(raw.map((e) => e.toString()));
      } else if (raw is Map) {
        errors.addAll(raw.values.map((e) => e.toString()));
      }
      final msg = J.str(m['message']);
      return ApiException(
        msg.isEmpty ? _defaultMessage(statusCode) : msg,
        code: J.str(m['code'], 'ERROR'),
        statusCode: statusCode,
        errors: errors,
        retryAfter: J.intOrNull(m['retry_after']) ?? retryAfter,
      );
    }
    return ApiException(
      _defaultMessage(statusCode),
      code: statusCode == 401 ? 'UNAUTHENTICATED' : 'ERROR',
      statusCode: statusCode,
      retryAfter: retryAfter,
    );
  }

  static String _defaultMessage(int? status) {
    switch (status) {
      case 401:
        return 'Session expired. Please log in again.';
      case 404:
        return 'Not found';
      case 413:
        return 'File is too large';
      case 500:
        return 'Server error. Please try again.';
      default:
        return 'Something went wrong${status != null ? ' ($status)' : ''}';
    }
  }
}

/// Lenient JSON value readers. Numbers may arrive as int, double or string.
class J {
  J._();

  static double dbl(dynamic v, [double fallback = 0]) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  static double? dblOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int integer(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt() ?? fallback;
    if (v is bool) return v ? 1 : 0;
    return fallback;
  }

  static int? intOrNull(dynamic v) {
    if (v == null) return null;
    if (v is String && v.isEmpty) return null;
    return integer(v);
  }

  static String str(dynamic v, [String fallback = '']) {
    if (v == null) return fallback;
    return v.toString();
  }

  /// Null for null or empty string.
  static String? strOrNull(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  static bool boolean(dynamic v, [bool fallback = false]) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.toLowerCase();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no' || s.isEmpty) return false;
    }
    return fallback;
  }

  static Map<String, dynamic> map(dynamic v) {
    if (v is Map) return Map<String, dynamic>.from(v);
    return <String, dynamic>{};
  }

  static Map<String, dynamic>? mapOrNull(dynamic v) {
    if (v is Map) return Map<String, dynamic>.from(v);
    return null;
  }

  static List<dynamic> list(dynamic v) {
    if (v is List) return v;
    return const [];
  }

  static List<T> listOf<T>(dynamic v, T Function(Map<String, dynamic>) f) {
    return list(v).whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList();
  }

  static List<String> strings(dynamic v) =>
      list(v).where((e) => e != null).map((e) => e.toString()).toList();

  /// Parses `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS`.
  static DateTime? date(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    if (s.isEmpty || s.startsWith('0000')) return null;
    return DateTime.tryParse(s.replaceFirst(' ', 'T'));
  }
}

/// A value returned by a write call together with the server's message.
class Saved<T> {
  final T value;
  final String message;
  const Saved(this.value, this.message);
}
