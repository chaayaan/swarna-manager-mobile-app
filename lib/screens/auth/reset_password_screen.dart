import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/snack.dart';
import 'login_screen.dart';

/// Last step of forgot password. [resetToken] lives only in this widget:
/// it is never saved or logged, and it is lost when the screen closes.
class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final String resetToken;

  const ResetPasswordScreen({super.key, required this.email, required this.resetToken});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _leaving = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    try {
      final msg = await auth.resetPassword(
        email: widget.email,
        resetToken: widget.resetToken,
        password: _password.text,
        confirm: _confirm.text,
      );
      if (!mounted) return;
      _leaving = true;
      showSuccess(context, msg);
      LoginScreen.openWithEmail(context, widget.email);
    } on ApiException catch (e) {
      if (!mounted) return;
      showError(context, e);
      if (e.code == 'RESET_EXPIRED') {
        // Back to Forgot password (OTP screen was replaced by this one).
        _leaving = true;
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _confirmLeave() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel password reset?',
      message: 'You will need to request a new code to reset your password.',
      confirmText: 'Cancel reset',
      cancelText: 'Stay',
      destructive: true,
    );
    if (ok && mounted) {
      setState(() => _leaving = true);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _confirmLeave();
      },
      child: Scaffold(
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
                    AuthHeader(
                      icon: Icons.lock_reset_outlined,
                      title: 'Set a new password',
                      subtitle: Text(widget.email),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'New password *',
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
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        const Icon(Icons.devices_outlined, size: 20, color: AppColors.warning),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text("You'll be logged out on every device.", style: t.bodyMedium),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    BusyButton(label: 'Change password', busy: busy, onPressed: _submit),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
