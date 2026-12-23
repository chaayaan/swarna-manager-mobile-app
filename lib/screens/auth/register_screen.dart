import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meta_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/snack.dart';
import 'login_screen.dart';
import 'otp_verify_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final rules = context.read<MetaProvider>().meta.otp;
    final email = _email.text.trim();
    try {
      final sent = await auth.register(
        name: _name.text,
        email: email,
        phone: _phone.text,
        password: _password.text,
        confirm: _confirm.text,
      );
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
      switch (e.code) {
        case 'OTP_COOLDOWN':
          // A code was sent seconds ago; the server kept the latest form data.
          showError(context, e);
          _openOtp(
            email: email,
            resendIn: e.retryAfter ?? rules.resendSeconds,
            otpLength: rules.length,
            notice: e.message,
          );
        case 'EMAIL_TAKEN':
          showError(context, e,
              actionLabel: 'Log in',
              onAction: () => LoginScreen.openWithEmail(context, email));
        default:
          // VALIDATION lists its errors; OTP_LIMIT / MAIL_FAILED show the message.
          showError(context, e);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// `push`, not replace: "Wrong email? Go back" returns to this filled form.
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
        purpose: 'register',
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
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Set up your owner account. You will add your shop details next.',
                    style: t.bodyMedium?.copyWith(color: AppColors.muted)),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                      labelText: 'Full name *', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => requiredValidator(v, 'Name'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                      labelText: 'Email *', prefixIcon: Icon(Icons.mail_outline)),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Email is required';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                      labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Password *',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Password is required';
                    if (v.length < 6) return 'At least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                      labelText: 'Confirm password *', prefixIcon: Icon(Icons.lock_outline)),
                  validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 24),
                BusyButton(label: 'Continue — verify email', busy: busy, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
