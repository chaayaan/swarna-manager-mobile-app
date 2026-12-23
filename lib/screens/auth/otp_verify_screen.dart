import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meta_provider.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/common.dart';
import '../../widgets/otp_input.dart';
import '../../widgets/snack.dart';
import 'login_screen.dart';
import 'reset_password_screen.dart';

/// Enter the emailed code. Shared by sign-up (`purpose: 'register'`) and
/// forgot password (`purpose: 'reset'`). The code never reaches the app from
/// the server: the user types it and only the server checks it.
class OtpVerifyScreen extends StatefulWidget {
  final String email;
  final String purpose;
  final int resendIn;
  final int otpLength;

  /// Seconds until the code expires (falls back to `meta.otp.ttl_seconds`).
  final int? expiresIn;

  /// Optional info line shown above the boxes (e.g. a cooldown message).
  final String? notice;

  const OtpVerifyScreen({
    super.key,
    required this.email,
    required this.purpose,
    this.resendIn = 60,
    this.otpLength = 6,
    this.expiresIn,
    this.notice,
  });

  bool get isRegister => purpose == 'register';

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final _otpKey = GlobalKey<OtpInputState>();
  Timer? _timer;
  int _secondsLeft = 0;
  bool _busy = false;
  bool _resending = false;
  String? _error;
  String _code = '';
  late int _otpLength = widget.otpLength;
  late int? _expiresIn = widget.expiresIn;

  @override
  void initState() {
    super.initState();
    _startCountdown(widget.resendIn);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds < 0 ? 0 : seconds);
    if (_secondsLeft == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  Future<void> _submit(String code) async {
    if (_busy || code.length != _otpLength) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    try {
      if (widget.isRegister) {
        // On success the status becomes needsShop / authenticated and
        // AuthGate replaces the whole stack with Shop Setup (or Home).
        await auth.registerVerify(email: widget.email, otp: code);
      } else {
        final token = await auth.verifyResetOtp(email: widget.email, otp: code);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(email: widget.email, resetToken: token),
        ));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_handleFatal(e)) return;
      switch (e.code) {
        case 'OTP_EXPIRED':
        case 'OTP_LOCKED':
          _startCountdown(0);
          break;
        case 'NETWORK':
          // Keep the typed code so the user can retry.
          setState(() => _error = e.message);
          return;
      }
      _otpKey.currentState?.clear();
      setState(() {
        _code = '';
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Errors that leave this screen. Returns true when handled.
  bool _handleFatal(ApiException e) {
    switch (e.code) {
      case 'EMAIL_TAKEN':
        showError(context, e);
        LoginScreen.openWithEmail(context, widget.email);
        return true;
      case 'OTP_NOT_FOUND':
        // Sign-up expired: back to the filled Register form.
        showError(context, e);
        Navigator.of(context).pop();
        return true;
    }
    return false;
  }

  Future<void> _resend() async {
    if (_resending || _busy || _secondsLeft > 0) return;
    setState(() => _resending = true);
    final auth = context.read<AuthProvider>();
    try {
      final sent = await auth.resendOtp(email: widget.email, purpose: widget.purpose);
      if (!mounted) return;
      showSuccess(context, sent.message);
      _otpLength = sent.value.otpLength;
      _expiresIn = sent.value.expiresIn;
      _startCountdown(sent.value.resendIn);
      _otpKey.currentState?.clear();
      setState(() {
        _code = '';
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_handleFatal(e)) return;
      showError(context, e);
      if (e.statusCode == 429 || e.statusCode == 503) {
        _startCountdown(e.retryAfter ?? 60);
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = context.select<MetaProvider, int>((m) => m.meta.otp.ttlSeconds);
    final minutes = ((_expiresIn ?? rules) / 60).ceil();
    final t = Theme.of(context).textTheme;
    final locked = _busy || _resending;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthHeader(
                  icon: widget.isRegister ? Icons.mark_email_read_outlined : Icons.key_outlined,
                  title: widget.isRegister ? 'Verify your email' : 'Enter reset code',
                  subtitle: Text.rich(TextSpan(children: [
                    TextSpan(text: 'We sent a $_otpLength-digit code to\n'),
                    TextSpan(
                      text: widget.email,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                  ])),
                ),
                const SizedBox(height: 8),
                Text(
                  'Expires in $minutes minute${minutes == 1 ? '' : 's'}. Check your spam folder.',
                  textAlign: TextAlign.center,
                  style: t.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 24),
                if (widget.notice != null && widget.notice!.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(widget.notice!),
                  ),
                  const SizedBox(height: 16),
                ],
                OtpInput(
                  key: _otpKey,
                  length: _otpLength,
                  enabled: !locked,
                  hasError: _error != null,
                  onChanged: (v) => setState(() {
                    _code = v;
                    if (_error != null && v.isNotEmpty) _error = null;
                  }),
                  onCompleted: _submit,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: AppColors.danger)),
                ],
                const SizedBox(height: 24),
                BusyButton(
                  label: 'Verify',
                  busy: _busy,
                  onPressed: _code.length == _otpLength && !_resending ? () => _submit(_code) : null,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Didn't get it?"),
                    if (_resending)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    else
                      TextButton(
                        onPressed: _secondsLeft > 0 || _busy ? null : _resend,
                        child: Text(_secondsLeft > 0 ? 'Resend in ${_secondsLeft}s' : 'Resend code'),
                      ),
                  ],
                ),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  child: const Text('Wrong email? Go back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
