import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meta_provider.dart';
import '../../providers/shop_provider.dart';
import '../../services/shop_service.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/image_pick.dart';
import '../../widgets/net_image.dart';
import '../../widgets/snack.dart';

/// Create (onboarding) or edit the shop.
class ShopSetupScreen extends StatefulWidget {
  final bool onboarding;
  const ShopSetupScreen({super.key, this.onboarding = false});

  @override
  State<ShopSetupScreen> createState() => _ShopSetupScreenState();
}

class _ShopSetupScreenState extends State<ShopSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _tagline, _address, _email, _phone, _whatsapp,
      _website, _terms;
  String? _logoPath;
  bool _removeLogo = false;
  String? _logoUrl;

  @override
  void initState() {
    super.initState();
    final shop = context.read<AuthProvider>().shop;
    _name = TextEditingController(text: shop?.shopName ?? '');
    _tagline = TextEditingController(text: shop?.shopTagline ?? '');
    _address = TextEditingController(text: shop?.shopAddress ?? '');
    _email = TextEditingController(text: shop?.contactEmail ?? '');
    _phone = TextEditingController(text: shop?.contactPhone ?? '');
    _whatsapp = TextEditingController(text: shop?.contactWhatsapp ?? '');
    _website = TextEditingController(text: shop?.shopWebsite ?? '');
    _terms = TextEditingController(
        text: shop?.invoiceTerms ?? (shop?.invoiceTermsList ?? []).join('\n'));
    _logoUrl = shop?.shopLogoUrl;
  }

  @override
  void dispose() {
    for (final c in [_name, _tagline, _address, _email, _phone, _whatsapp, _website, _terms]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final max = context.read<MetaProvider>().meta.uploads.shopLogoMax;
    final path = await pickImageFile(context, maxBytes: max);
    if (path != null) {
      setState(() {
        _logoPath = path;
        _removeLogo = false;
      });
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final input = ShopInput(
      shopName: _name.text.trim(),
      shopTagline: _tagline.text.trim(),
      shopAddress: _address.text.trim(),
      contactEmail: _email.text.trim(),
      contactPhone: _phone.text.trim(),
      contactWhatsapp: _whatsapp.text.trim(),
      shopWebsite: _website.text.trim(),
      invoiceTerms: _terms.text.trim(),
      logoPath: _logoPath,
      removeLogo: _removeLogo,
    );
    try {
      final msg = await context.read<ShopProvider>().save(input);
      if (!mounted) return;
      showSuccess(context, msg);
      if (!widget.onboarding && Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(context,
        title: 'Log out?', message: 'You can finish shop setup later.', confirmText: 'Log out');
    if (ok && mounted) await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<ShopProvider>().saving;
    final t = Theme.of(context).textTheme;
    Widget logo;
    if (_logoPath != null) {
      logo = ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.file(File(_logoPath!), width: 96, height: 96, fit: BoxFit.cover),
      );
    } else if (!_removeLogo && _logoUrl != null) {
      logo = NetImage(url: _logoUrl, size: 96, radius: 20, placeholder: Icons.storefront);
    } else {
      logo = const NetImage(url: null, size: 96, radius: 20, placeholder: Icons.storefront);
    }
    final hasLogo = _logoPath != null || (!_removeLogo && _logoUrl != null);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.onboarding ? 'Set up your shop' : 'My Shop'),
        actions: [
          if (widget.onboarding)
            IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Log out'),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (widget.onboarding) ...[
              Text('Add your shop details. They appear on every invoice (memo).',
                  style: t.bodyMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 16),
            ],
            Center(
              child: Column(children: [
                GestureDetector(onTap: _pickLogo, child: logo),
                const SizedBox(height: 8),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  TextButton.icon(
                    onPressed: _pickLogo,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(hasLogo ? 'Change logo' : 'Add logo'),
                  ),
                  if (hasLogo)
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _logoPath = null;
                        _removeLogo = _logoUrl != null;
                      }),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Remove'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Shop',
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Shop name *', prefixIcon: Icon(Icons.storefront_outlined)),
                  validator: (v) => requiredValidator(v, 'Shop name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tagline,
                  decoration: const InputDecoration(
                      labelText: 'Tagline', prefixIcon: Icon(Icons.short_text)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Address', prefixIcon: Icon(Icons.location_on_outlined)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Contact',
              child: Column(children: [
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsapp,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'WhatsApp', prefixIcon: Icon(Icons.chat_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _website,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                      labelText: 'Website', prefixIcon: Icon(Icons.language)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Invoice terms',
              child: TextFormField(
                controller: _terms,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'One term per line\ne.g. Goods once sold are not returnable',
                  alignLabelWithHint: true,
                ),
              ),
            ),
            const SizedBox(height: 20),
            BusyButton(
              label: widget.onboarding ? 'Create shop' : 'Save changes',
              busy: saving,
              onPressed: _save,
              icon: Icons.check,
            ),
          ],
        ),
      ),
    );
  }
}
