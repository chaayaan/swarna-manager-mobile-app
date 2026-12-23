import '../core/api_response.dart';

/// `data` of register.php / resend_otp.php / forgot_password.php.
class OtpSent {
  final String email;
  final String purpose; // 'register' | 'reset'
  final int otpLength;
  final int expiresIn; // seconds
  final int resendIn; // seconds

  const OtpSent({
    required this.email,
    required this.purpose,
    required this.otpLength,
    required this.expiresIn,
    required this.resendIn,
  });

  factory OtpSent.fromJson(Map<String, dynamic> j) => OtpSent(
        email: J.str(j['email']),
        purpose: J.str(j['purpose']),
        otpLength: J.integer(j['otp_length'], 6),
        expiresIn: J.integer(j['expires_in'], 600),
        resendIn: J.integer(j['resend_in'], 60),
      );
}

/// `meta.otp`. Defaults apply until meta has loaded.
class OtpRules {
  final int length;
  final int ttlSeconds;
  final int resendSeconds;
  final int maxPerHour;
  final int maxAttempts;
  final int resetTokenSeconds;

  const OtpRules({
    this.length = 6,
    this.ttlSeconds = 600,
    this.resendSeconds = 60,
    this.maxPerHour = 5,
    this.maxAttempts = 5,
    this.resetTokenSeconds = 900,
  });

  factory OtpRules.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const OtpRules();
    const d = OtpRules();
    return OtpRules(
      length: J.integer(j['length'], d.length),
      ttlSeconds: J.integer(j['ttl_seconds'], d.ttlSeconds),
      resendSeconds: J.integer(j['resend_seconds'], d.resendSeconds),
      maxPerHour: J.integer(j['max_per_hour'], d.maxPerHour),
      maxAttempts: J.integer(j['max_attempts'], d.maxAttempts),
      resetTokenSeconds: J.integer(j['reset_token_seconds'], d.resetTokenSeconds),
    );
  }
}
