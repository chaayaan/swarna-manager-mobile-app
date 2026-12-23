import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/snack.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    try {
      final msg = await context.read<ProfileProvider>().changePassword(
            current: _current.text,
            newPassword: _new.text,
            confirm: _confirm.text,
          );
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<ProfileProvider>().saving;
    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('After changing your password, other devices will be logged out.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            SectionCard(
              child: Column(children: [
                TextFormField(
                  controller: _current,
                  obscureText: _obscure,
                  decoration: deco('Current password'),
                  validator: (v) => requiredValidator(v, 'Current password'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _new,
                  obscureText: _obscure,
                  decoration: deco('New password'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'New password is required';
                    if (v.length < 6) return 'At least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  decoration: deco('Confirm new password'),
                  validator: (v) => v != _new.text ? 'Passwords do not match' : null,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            BusyButton(label: 'Update password', busy: saving, onPressed: _save, icon: Icons.check),
          ],
        ),
      ),
    );
  }
}
