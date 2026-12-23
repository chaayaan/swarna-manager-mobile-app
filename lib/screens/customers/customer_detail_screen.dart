import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../providers/customer_provider.dart';
import '../../services/customer_service.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/error_view.dart';
import '../../widgets/snack.dart';
import '../../widgets/status_chip.dart';
import '../orders/order_detail_screen.dart';
import '../sales/sale_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final int customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  CustomerDetail? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await context.read<CustomerProvider>().detail(widget.customerId);
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => CustomerFormScreen(customer: _data!.customer)));
    if (saved == true) _load();
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(context,
        title: 'Delete customer?',
        message: 'This removes ${_data!.customer.customerName} from your customer list.',
        confirmText: 'Delete',
        destructive: true,
        icon: Icons.delete_outline);
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<CustomerProvider>().delete(widget.customerId);
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer'),
        actions: [
          if (d != null) ...[
            IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined), tooltip: 'Edit'),
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline), tooltip: 'Delete'),
          ],
        ],
      ),
      body: d == null
          ? (_loading
              ? const Center(child: CircularProgressIndicator())
              : ErrorView(error: _error ?? 'Not found', onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _profileCard(context, d),
                  const SizedBox(height: 16),
                  Text('Orders (${d.orders.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (d.orders.isEmpty) const _Muted('No orders'),
                  for (final o in d.orders)
                    _HistoryTile(
                      title: '${o.displayNo} · ${Fmt.ellipsis(o.itemNames, 36)}',
                      subtitle: 'Delivery ${Fmt.date(o.deliveryDate)}',
                      total: o.totalAmount,
                      due: o.due,
                      status: o.status,
                      onTap: () => _push(OrderDetailScreen(orderId: o.id)),
                    ),
                  const SizedBox(height: 16),
                  Text('Sales (${d.sales.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (d.sales.isEmpty) const _Muted('No sales'),
                  for (final s in d.sales)
                    _HistoryTile(
                      title: '${s.displayNo} · ${Fmt.ellipsis(s.itemNames, 36)}',
                      subtitle: Fmt.date(s.saleDate),
                      total: s.totalAmount,
                      due: s.due,
                      status: s.status,
                      onTap: () => _push(SaleDetailScreen(saleId: s.id)),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _profileCard(BuildContext context, CustomerDetail d) {
    final c = d.customer;
    final t = Theme.of(context).textTheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              child: Text(c.initial,
                  style: const TextStyle(
                      color: AppColors.primary, fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.customerName, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text('Since ${Fmt.date(c.createdAt)}', style: t.bodySmall?.copyWith(color: AppColors.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          if (c.phone != null) InfoRow('Phone', c.phone!, icon: Icons.phone_outlined),
          if (c.email != null) InfoRow('Email', c.email!, icon: Icons.mail_outline),
          if (c.address != null) InfoRow('Address', c.address!, icon: Icons.location_on_outlined),
          if (c.nid != null) InfoRow('NID', c.nid!, icon: Icons.badge_outlined),
          const Divider(height: 20),
          InfoRow('Orders / Sales', '${c.orderCount} / ${c.saleCount}'),
          InfoRow('Total due', Fmt.money(c.due),
              bold: true, color: c.due > 0 ? AppColors.danger : AppColors.success),
        ],
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  final String text;
  const _Muted(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, style: const TextStyle(color: AppColors.muted)),
      );
}

class _HistoryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final double total;
  final double due;
  final String status;
  final VoidCallback onTap;

  const _HistoryTile({
    required this.title,
    required this.subtitle,
    required this.total,
    required this.due,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(due > 0 ? '$subtitle · Due ${Fmt.money(due)}' : subtitle,
              style: t.bodySmall),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.money(total), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              StatusChip(status, dense: true),
            ],
          ),
        ),
      ),
    );
  }
}
