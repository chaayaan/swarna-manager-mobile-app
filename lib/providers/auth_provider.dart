import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/api_response.dart';
import '../core/storage.dart';
import '../models/otp.dart';
import '../models/shop.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, unauthenticated, needsShop, authenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _service;
  final TokenStorage _storage;

  AuthStatus status = AuthStatus.unknown;
  User? user;
  Shop? shop;
  bool busy = false;

  /// Error from the start-up check (network down etc.).
  ApiException? bootError;

  /// Set when the server forced a logout (401) so Login can explain why.
  String? sessionMessage;

  String? _deviceName;
  bool _loggingOut = false;

  AuthProvider(this._service, this._storage, ApiClient api) {
    api.onUnauthenticated = _onUnauthenticated;
    api.onShopRequired = _onShopRequired;
  }

  bool get hasShop => shop != null;

  /// Splash / AuthGate: read the token and validate it with `auth/me.php`.
  Future<void> bootstrap() async {
    bootError = null;
    status = AuthStatus.unknown;
    notifyListeners();
    final token = await _storage.read();
    if (token == null || token.isEmpty) {
      _set(AuthStatus.unauthenticated);
      return;
    }
    try {
      final me = await _service.me();
      user = me.user;
      shop = me.shop;
      _set(me.hasShop ? AuthStatus.authenticated : AuthStatus.needsShop);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _storage.clear();
        _set(AuthStatus.unauthenticated);
      } else {
        bootError = e;
        notifyListeners();
      }
    }
  }

  Future<String> login(String email, String password) async {
    return _run(() async {
      final r = await _service.login(
        email: email.trim(),
        password: password,
        deviceName: await deviceName(),
      );
      await _accept(r);
      return r.message;
    });
  }

  /// Sign-up step 1: only emails a code. Does not log in.
  Future<Saved<OtpSent>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirm,
  }) {
    return _run(() => _service.register(
          name: name.trim(),
          email: email.trim(),
          phone: phone.trim(),
          password: password,
          confirm: confirm,
        ));
  }

  /// Sign-up step 2: saves the token like a login. Returns `has_shop`
  /// (AuthGate then shows Shop Setup or Home by itself).
  Future<bool> registerVerify({required String email, required String otp}) {
    return _run(() async {
      final r = await _service.registerVerify(
        email: email.trim(),
        otp: otp,
        deviceName: await deviceName(),
      );
      await _accept(r);
      return r.hasShop;
    });
  }

  Future<Saved<OtpSent>> resendOtp({required String email, required String purpose}) =>
      _run(() => _service.resendOtp(email: email.trim(), purpose: purpose));

  Future<Saved<OtpSent>> forgotPassword(String email) =>
      _run(() => _service.forgotPassword(email.trim()));

  /// Returns the one-time reset token. Callers keep it in memory only.
  Future<String> verifyResetOtp({required String email, required String otp}) =>
      _run(() => _service.verifyResetOtp(email: email.trim(), otp: otp));

  /// The server logs out every device, so the saved token is cleared too.
  Future<String> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String confirm,
  }) {
    return _run(() async {
      final msg = await _service.resetPassword(
        email: email.trim(),
        resetToken: resetToken,
        password: password,
        confirm: confirm,
      );
      await _storage.clear();
      user = null;
      shop = null;
      status = AuthStatus.unauthenticated;
      return msg;
    });
  }

  /// Email to put in the Login form (after a reset or EMAIL_TAKEN).
  String? loginEmail;

  void prefillLogin(String email) {
    loginEmail = email;
    notifyListeners();
  }

  /// Returns [loginEmail] once, then forgets it.
  String? takeLoginEmail() {
    final e = loginEmail;
    loginEmail = null;
    return e;
  }

  Future<void> logout({bool all = false}) async {
    busy = true;
    _loggingOut = true;
    notifyListeners();
    try {
      await _service.logout(all: all);
    } on ApiException {
      // Token may already be invalid; log out locally anyway.
    }
    await _storage.clear();
    user = null;
    shop = null;
    busy = false;
    _loggingOut = false;
    _set(AuthStatus.unauthenticated);
  }

  /// Refreshes user + shop from `auth/me.php` (silently).
  Future<void> refreshMe() async {
    try {
      final me = await _service.me();
      user = me.user;
      shop = me.shop;
      notifyListeners();
    } on ApiException {
      // Ignored: global handlers deal with 401.
    }
  }

  void setUser(User u) {
    user = u;
    notifyListeners();
  }

  /// Called after the shop is created or updated.
  void setShop(Shop s) {
    shop = s;
    if (status == AuthStatus.needsShop) {
      _set(AuthStatus.authenticated);
    } else {
      notifyListeners();
    }
  }

  Future<T> _run<T>(Future<T> Function() f) async {
    busy = true;
    sessionMessage = null;
    notifyListeners();
    try {
      return await f();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _accept(AuthResult r) async {
    if (r.token != null) await _storage.save(r.token!);
    user = r.user;
    shop = r.shop;
    status = r.hasShop ? AuthStatus.authenticated : AuthStatus.needsShop;
  }

  void _onUnauthenticated() {
    if (status == AuthStatus.unauthenticated || _loggingOut) return;
    user = null;
    shop = null;
    sessionMessage = 'Your session has expired. Please log in again.';
    _set(AuthStatus.unauthenticated);
  }

  void _onShopRequired() {
    if (status == AuthStatus.authenticated) {
      shop = null;
      _set(AuthStatus.needsShop);
    }
  }

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }

  /// `Android - <model>`
  Future<String> deviceName() async {
    if (_deviceName != null) return _deviceName!;
    var name = 'Flutter app';
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        name = 'Android - ${a.manufacturer} ${a.model}'.trim();
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        name = 'iOS - ${i.utsname.machine}';
      } else {
        name = '${Platform.operatingSystem} - Swarna Manager';
      }
    } catch (_) {}
    _deviceName = name;
    return name;
  }
}
