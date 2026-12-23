import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/net_image.dart';
import '../customers/customer_list_screen.dart';
import '../documents/document_list_screen.dart';
import '../expenses/expense_list_screen.dart';
import '../orders/order_list_screen.dart';
import '../sales/sale_list_screen.dart';
import '../shop/shop_setup_screen.dart';
import 'profile_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Future<void> _logout(BuildContext context) async {
    var all = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          icon: const Icon(Icons.logout, color: AppColors.primary),
          title: const Text('Log out?'),
          content: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: all,
            onChanged: (v) => setState(() => all = v ?? false),
            title: const Text('Log out from all devices'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AuthProvider>().logout(all: all);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final t = Theme.of(context).textTheme;
    Widget tile(IconData icon, String title, VoidCallback onTap, {String? subtitle, Color? color}) =>
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (color ?? AppColors.primary).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color ?? AppColors.primary, size: 22),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              onTap: () => _push(context, const ProfileScreen()),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  AvatarImage(url: user?.profileImageUrl, initials: user?.initials ?? '?', radius: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user?.name ?? '', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text(user?.email ?? '', style: t.bodySmall?.copyWith(color: AppColors.muted)),
                      if (auth.shop != null)
                        Text(auth.shop!.shopName, style: t.bodySmall?.copyWith(color: AppColors.primary)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(children: [
              tile(Icons.receipt_long_outlined, 'Order history',
                  () => _push(context, const OrderListScreen()),
                  subtitle: 'All custom orders & payments', color: AppColors.orange),
              const Divider(indent: 72),
              tile(Icons.history, 'Sales history', () => _push(context, const SaleListScreen()),
                  subtitle: 'All ready-made sales'),
              const Divider(indent: 72),
              tile(Icons.people_outline, 'Customers', () => _push(context, const CustomerListScreen()),
                  color: AppColors.info),
              const Divider(indent: 72),
              tile(Icons.account_balance_wallet_outlined, 'Expenses',
                  () => _push(context, const ExpenseListScreen()),
                  color: AppColors.danger),
            ]),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(children: [
              tile(Icons.storefront_outlined, 'My Shop', () => _push(context, const ShopSetupScreen()),
                  subtitle: 'Logo, contact & invoice terms', color: AppColors.gold),
              const Divider(indent: 72),
              tile(Icons.person_outline, 'Profile', () => _push(context, const ProfileScreen()),
                  color: AppColors.purple),
              const Divider(indent: 72),
              tile(Icons.folder_outlined, 'Documents', () => _push(context, const DocumentListScreen()),
                  subtitle: 'Trade licence, certificates…', color: AppColors.success),
            ]),
          ),
          const SizedBox(height: 16),
          Card(
            child: tile(Icons.logout, 'Log out', () => _logout(context), color: AppColors.danger),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('${AppConfig.appName} · v1.0.0',
                style: t.bodySmall?.copyWith(color: AppColors.muted)),
          ),
        ],
      ),
    );
  }
}
