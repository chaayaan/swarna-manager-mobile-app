import 'package:flutter/foundation.dart';

/// App-wide configuration.
class AppConfig {
  AppConfig._();

  /// Live server (release builds). Must end with a slash.
  static const String liveBaseUrl = 'https://example.com/api/';

  /// Local XAMPP (debug builds). Must end with a slash.
  /// Emulator: `http://10.0.2.2/jewellery_shop/api/` (default).
  /// Real phone on Wi-Fi: `http://<PC LAN IP>/jewellery_shop/api/`, set with
  /// `flutter run --dart-define=API_BASE_URL=http://192.168.0.105/jewellery_shop/api/`
  static const String localBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2/jewellery_shop/api/',
  );

  /// Force the live server even in debug: `flutter run --dart-define=USE_LIVE=true`
  static const bool _useLive = bool.fromEnvironment('USE_LIVE', defaultValue: false);

  static String get baseUrl => (kReleaseMode || _useLive) ? liveBaseUrl : localBaseUrl;

  static const Duration timeout = Duration(seconds: 20);

  static const String appName = 'Swarna Manager';
  static const String currency = '৳';
}
