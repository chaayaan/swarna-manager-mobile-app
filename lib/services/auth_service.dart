import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/otp.dart';
import '../models/shop.dart';
import '../models/user.dart';

class AuthResult {
  final String? token;
  final User user;
  final Shop? shop;
  final bool hasShop;
  final String message;

  const AuthResult({
    this.token,
    required this.user,
    this.shop,
    required this.hasShop,
    this.message = '',
  });

  factory AuthResult.fromResponse(ApiResponse r) {
    final m = r.map;
    final shop = Shop.maybe(m['shop']);
    return AuthResult(
      token: J.strOrNull(m['token']),
      user: User.fromJson(J.map(m['user'])),
      shop: shop,
      hasShop: m.containsKey('has_shop') ? J.boolean(m['has_shop']) : shop != null,
      message: r.message,
    );
  }
}

class AuthService {
  final ApiClient api;
  AuthService(this.api);

  Future<AuthResult> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final r = await api.post('auth/login.php', data: {
      'email': email,
      'password': password,
      'device_name': deviceName,
    });
    return AuthResult.fromResponse(r);
  }

  /// Sign-up step 1: checks the form and emails a code. No token, no account yet.
  Future<Saved<OtpSent>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirm,
  }) async {
    final r = await api.post('auth/register.php', data: {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'confirm': confirm,
    });
    return Saved(OtpSent.fromJson(r.map), r.message);
  }

  /// Sign-up step 2: creates the account and returns the token (like login).
  Future<AuthResult> registerVerify({
    required String email,
    required String otp,
    required String deviceName,
  }) async {
    final r = await api.post('auth/register_verify.php', data: {
      'email': email,
      'otp': otp,
      'device_name': deviceName,
    });
    return AuthResult.fromResponse(r);
  }

  /// [purpose] is `register` or `reset`. Older codes stop working.
  Future<Saved<OtpSent>> resendOtp({required String email, required String purpose}) async {
    final r = await api.post('auth/resend_otp.php', data: {'email': email, 'purpose': purpose});
    return Saved(OtpSent.fromJson(r.map), r.message);
  }

  /// Same answer whether or not the email has an account.
  Future<Saved<OtpSent>> forgotPassword(String email) async {
    final r = await api.post('auth/forgot_password.php', data: {'email': email});
    return Saved(OtpSent.fromJson(r.map), r.message);
  }

  /// Returns the one-time reset token. Keep it in memory only.
  Future<String> verifyResetOtp({required String email, required String otp}) async {
    final r = await api.post('auth/verify_reset_otp.php', data: {'email': email, 'otp': otp});
    return J.str(r.map['reset_token']);
  }

  /// Returns the server message. Every device is logged out afterwards.
  Future<String> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String confirm,
  }) async {
    final r = await api.post('auth/reset_password.php', data: {
      'email': email,
      'reset_token': resetToken,
      'password': password,
      'confirm': confirm,
    });
    return r.message;
  }

  Future<AuthResult> me() async =>
      AuthResult.fromResponse(await api.get('auth/me.php'));

  Future<String> logout({bool all = false}) async {
    final r = await api.post('auth/logout.php', data: {'all': all});
    return r.message;
  }
}
