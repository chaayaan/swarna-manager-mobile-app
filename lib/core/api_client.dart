import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'api_response.dart';
import 'config.dart';
import 'storage.dart';

/// Single shared HTTP client. Every call returns an [ApiResponse] or throws
/// an [ApiException].
class ApiClient {
  final TokenStorage storage;
  late final Dio dio;

  /// Called when the server answers 401 UNAUTHENTICATED (token already cleared).
  void Function()? onUnauthenticated;

  /// Called when the server answers 409 SHOP_REQUIRED.
  void Function()? onShopRequired;

  /// Sign-up / password-reset endpoints: always sent without a Bearer token.
  static const _publicAuthPaths = {
    'auth/register.php',
    'auth/register_verify.php',
    'auth/resend_otp.php',
    'auth/forgot_password.php',
    'auth/verify_reset_otp.php',
    'auth/reset_password.php',
  };

  static String _norm(String path) => path.startsWith('/') ? path.substring(1) : path;

  /// Auth endpoints (except `auth/me.php`) never trigger the global handlers:
  /// their screens handle every error (OTP 429 / 410 / 503 included).
  static bool _skipGlobalHandling(String path) {
    final p = _norm(path);
    return p.startsWith('auth/') && p != 'auth/me.php';
  }

  ApiClient(this.storage) {
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: AppConfig.timeout,
      receiveTimeout: AppConfig.timeout,
      sendTimeout: AppConfig.timeout,
      headers: {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: _onRequest,
      onError: _onError,
    ));
  }

  Future<void> _onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final token = _publicAuthPaths.contains(_norm(options.path))
        ? null
        : await storage.read();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<void> _onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final apiError = _toApiException(err);
    if (_skipGlobalHandling(err.requestOptions.path)) {
      // The auth screens handle these themselves.
    } else if (apiError.statusCode == 401 && apiError.code == 'UNAUTHENTICATED') {
      await storage.clear();
      onUnauthenticated?.call();
    } else if (apiError.statusCode == 409 && apiError.code == 'SHOP_REQUIRED') {
      onShopRequired?.call();
    }
    handler.next(DioException(
      requestOptions: err.requestOptions,
      response: err.response,
      type: err.type,
      error: apiError,
      message: apiError.message,
    ));
  }

  ApiException _toApiException(DioException err) {
    if (err.error is ApiException) return err.error as ApiException;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return ApiException.network();
      case DioExceptionType.badResponse:
        final res = err.response;
        return ApiResponse.errorFromBody(_decode(res?.data),
            statusCode: res?.statusCode, retryAfter: _retryAfter(res));
      case DioExceptionType.cancel:
        return const ApiException('Request cancelled', code: 'CANCELLED');
      case DioExceptionType.badCertificate:
        return const ApiException('Bad certificate', code: 'NETWORK');
      default:
        if (err.response == null) return ApiException.network();
        return ApiResponse.errorFromBody(_decode(err.response?.data),
            statusCode: err.response?.statusCode, retryAfter: _retryAfter(err.response));
    }
  }

  static int? _retryAfter(Response<dynamic>? res) =>
      int.tryParse(res?.headers.value('retry-after')?.trim() ?? '');

  static dynamic _decode(dynamic data) {
    if (data is String) {
      final s = data.trim();
      if (s.isEmpty) return null;
      try {
        return jsonDecode(s);
      } catch (_) {
        return null;
      }
    }
    return data;
  }

  Future<ApiResponse> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final res = await call();
      return ApiResponse.parse(_decode(res.data), statusCode: res.statusCode);
    } on DioException catch (e) {
      throw _toApiException(e);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('Invalid response from server',
          code: 'BAD_RESPONSE');
    }
  }

  static Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.isEmpty) return;
      out[k] = v is bool ? (v ? 1 : 0) : v;
    });
    return out;
  }

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: _cleanQuery(query)));

  Future<ApiResponse> post(String path,
          {Object? data, Map<String, dynamic>? query}) =>
      _send(() => dio.post(path,
          data: data ?? <String, dynamic>{},
          queryParameters: _cleanQuery(query)));

  Future<ApiResponse> put(String path,
          {Object? data, Map<String, dynamic>? query}) =>
      _send(() => dio.put(path,
          data: data ?? <String, dynamic>{},
          queryParameters: _cleanQuery(query)));

  Future<ApiResponse> delete(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.delete(path, queryParameters: _cleanQuery(query)));

  /// Multipart upload. Dio sets the multipart content type with boundary.
  Future<ApiResponse> postForm(String path, FormData form,
          {Map<String, dynamic>? query}) =>
      _send(() => dio.post(
            path,
            data: form,
            queryParameters: _cleanQuery(query),
            options: Options(
              contentType: 'multipart/form-data',
              sendTimeout: const Duration(seconds: 120),
              receiveTimeout: const Duration(seconds: 60),
            ),
          ));

  /// Downloads a binary file (with the Bearer header) to [savePath].
  Future<void> download(String path, String savePath,
      {Map<String, dynamic>? query}) async {
    try {
      await dio.download(
        path,
        savePath,
        queryParameters: _cleanQuery(query),
        options: Options(
          receiveTimeout: const Duration(seconds: 120),
          headers: {'Accept': '*/*'},
        ),
      );
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }
}
