import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meta_provider.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/common.dart';
import '../../widgets/snack.dart';
import 'otp_verify_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  static const routeName = '/forgot-password';

  /// Email typed on the Login screen, if any.
  final String? email;

  const ForgotPasswordScreen({super.key, this.email});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email?.trim() ?? '');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final rules = context.read<MetaProvider>().meta.otp;
    final email = _email.text.trim();
    try {
      final sent = await auth.forgotPassword(email);
      if (!mounted) return;
      showSuccess(context, sent.message);
      _openOtp(
        email: sent.value.email.isEmpty ? email : sent.value.email,
        resendIn: sent.value.resendIn,
        otpLength: sent.value.otpLength,
        expiresIn: sent.value.expiresIn,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showError(context, e);
      if (e.code == 'OTP_COOLDOWN') {
        // A code was sent moments ago: let the user type it.
        _openOtp(
          email: email,
          resendIn: e.retryAfter ?? rules.resendSeconds,
          otpLength: rules.length,
          notice: e.message,
        );
      }
    }
  }

  void _openOtp({
    required String email,
    required int resendIn,
    required int otpLength,
    int? expiresIn,
    String? notice,
  }) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => OtpVerifyScreen(
        email: email,
        purpose: 'reset',
        resendIn: resendIn,
        otpLength: otpLength,
        expiresIn: expiresIn,
        notice: notice,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthHeader(
                    icon: Icons.key_outlined,
                    title: 'Forgot password?',
                    subtitle: Text("We'll email you a 6-digit code"),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    onFieldSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                        labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email is required';
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  BusyButton(label: 'Send reset code', busy: busy, onPressed: _submit),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Remembered it?'),
                      TextButton(
                        onPressed: busy ? null : () => Navigator.of(context).pop(),
                        child: const Text('Back to log in'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
