import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meta_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/image_pick.dart';
import '../../widgets/net_image.dart';
import '../../widgets/snack.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _phone, _address;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    _name = TextEditingController(text: u?.name ?? '');
    _phone = TextEditingController(text: u?.phone ?? '');
    _address = TextEditingController(text: u?.address ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = context.read<ProfileProvider>();
    await p.load();
    final u = p.data?.user;
    if (u != null && mounted) {
      _name.text = u.name;
      _phone.text = u.phone ?? '';
      _address.text = u.address ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    try {
      final msg = await context.read<ProfileProvider>().update(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            address: _address.text.trim(),
          );
      if (mounted) showSuccess(context, msg);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _photoMenu(bool hasPhoto) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(hasPhoto ? 'Change photo' : 'Add photo'),
            onTap: () => Navigator.pop(ctx, 'change'),
          ),
          if (hasPhoto)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
        ]),
      ),
    );
    if (!mounted || action == null) return;
    final p = context.read<ProfileProvider>();
    try {
      if (action == 'change') {
        final path = await pickImageFile(context,
            maxBytes: context.read<MetaProvider>().meta.uploads.profilePhotoMax);
        if (path == null) return;
        final msg = await p.uploadPhoto(path);
        if (mounted) showSuccess(context, msg);
      } else {
        final ok = await showConfirmDialog(context,
            title: 'Remove photo?', message: 'Your profile photo will be removed.',
            confirmText: 'Remove', destructive: true);
        if (!ok) return;
        final msg = await p.removePhoto();
        if (mounted) showSuccess(context, msg);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = context.watch<ProfileProvider>();
    final user = auth.user;
    final t = Theme.of(context).textTheme;
    final hasPhoto = user?.profileImageUrl != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        bottom: p.loading
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Stack(children: [
                  AvatarImage(url: user?.profileImageUrl, initials: user?.initials ?? '?', radius: 48),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: p.photoBusy ? null : () => _photoMenu(hasPhoto),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: p.photoBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Center(child: Text(user?.email ?? '', style: t.bodyMedium?.copyWith(color: AppColors.muted))),
              if (user?.role.isNotEmpty == true)
                Center(child: Text(Fmt.capitalize(user!.role), style: t.labelMedium)),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Personal info',
                child: Column(children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name *', prefixIcon: Icon(Icons.person_outline)),
                    validator: (v) => requiredValidator(v, 'Name'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Address', prefixIcon: Icon(Icons.location_on_outlined)),
                  ),
                  const SizedBox(height: 16),
                  BusyButton(label: 'Save profile', busy: p.saving, onPressed: _save, icon: Icons.check),
                ]),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.lock_reset),
                    title: const Text('Change password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
                  ),
                  if (p.data != null) ...[
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.folder_outlined),
                      title: const Text('Documents'),
                      trailing: Text('${p.data!.documents}'),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.event_available_outlined),
                      title: const Text('Member since'),
                      trailing: Text(Fmt.date(user?.createdAt)),
                    ),
                  ],
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
