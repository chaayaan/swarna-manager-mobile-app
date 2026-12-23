import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../invoice/invoice_pdf.dart';
import '../../models/order.dart';
import '../../widgets/payments_card.dart';
import '../../providers/meta_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/error_view.dart';
import '../../widgets/invoice_button.dart';
import '../../widgets/payment_progress.dart';
import '../../widgets/payment_sheet.dart';
import '../../widgets/snack.dart';
import '../../widgets/status_chip.dart';
import 'order_form_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  final OrderWithShop? initial;
  const OrderDetailScreen({super.key, required this.orderId, this.initial});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late OrderWithShop? _data = widget.initial;
  Object? _error;
  bool _loading = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_data == null) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await context.read<OrderProvider>().detail(widget.orderId);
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

  Future<void> _changeStatus(Order o, String status) async {
    if (status == o.status) return;
    if (status == 'delivered') {
      final ok = await showConfirmDialog(context,
          title: 'Mark as delivered?',
          message: 'Once delivered, the status can never be changed again.',
          confirmText: 'Mark delivered',
          icon: Icons.local_shipping_outlined);
      if (!ok) return;
    } else if (status == 'cancelled') {
      final ok = await showConfirmDialog(context,
          title: 'Cancel order?',
          message: 'Mark order ${o.displayNo} as cancelled?',
          confirmText: 'Cancel order',
          cancelText: 'Keep',
          destructive: true,
          icon: Icons.cancel_outlined);
      if (!ok) return;
    }
    if (!mounted) return;
    await _run(() => context
        .read<OrderProvider>()
        .changeStatus(o.id, status, (m) => showSuccess(context, m)));
  }

  Future<void> _addPayment(Order o) async {
    final input = await showPaymentSheet(context, due: o.due);
    if (input == null || !mounted) return;
    await _run(() => context
        .read<OrderProvider>()
        .addPayment(o.id, input, (m) => showSuccess(context, m)));
  }

  Future<void> _run(Future<OrderWithShop> Function() call) async {
    setState(() => _busy = true);
    try {
      final r = await call();
      if (mounted) setState(() => _data = r);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Order o) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => OrderFormScreen(order: o)));
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final o = d?.order;
    return Scaffold(
      appBar: AppBar(
        title: Text(o == null ? 'Order' : 'Order ${o.displayNo}'),
        actions: [
          if (o != null && !o.isLocked)
            IconButton(onPressed: () => _edit(o), icon: const Icon(Icons.edit_outlined), tooltip: 'Edit'),
          if (o != null) InvoiceButton(data: () => InvoiceData.fromOrder(o), shop: d!.shop),
        ],
        bottom: _busy
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      bottomNavigationBar: o != null && o.due > 0 && o.status != 'cancelled'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _addPayment(o),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text('Add payment · Due ${Fmt.money(o.due)}'),
                ),
              ),
            )
          : null,
      body: o == null
          ? (_loading || _error == null
              ? const Center(child: CircularProgressIndicator())
              : ErrorView(error: _error!, onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (o.isLocked) ...[
                    const LockBanner('Fully paid — this order is locked. Only the status can change.'),
                    const SizedBox(height: 12),
                  ],
                  _HeaderCard(order: o),
                  const SizedBox(height: 12),
                  _StatusCard(
                    order: o,
                    busy: _busy,
                    onChange: (s) => _changeStatus(o, s),
                  ),
                  const SizedBox(height: 12),
                  _ItemsCard(order: o),
                  const SizedBox(height: 12),
                  _TotalsCard(order: o),
                  const SizedBox(height: 12),
                  PaymentsCard(payments: o.payments),
                  if (o.note != null && o.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SectionCard(title: 'Note', child: Text(o.note!)),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final Order order;
  const _HeaderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = Theme.of(context).textTheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(o.customerName, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            StatusChip(o.status),
          ]),
          const SizedBox(height: 8),
          if (o.phone != null) InfoRow('Phone', o.phone!, icon: Icons.phone_outlined),
          if (o.address != null) InfoRow('Address', o.address!, icon: Icons.location_on_outlined),
          InfoRow('Order date', Fmt.date(o.createdAt), icon: Icons.event_outlined),
          InfoRow('Delivery', Fmt.date(o.deliveryDate), icon: Icons.local_shipping_outlined),
          if (o.totalWeight.gram > 0) InfoRow('Total weight', o.totalWeight.text, icon: Icons.scale_outlined),
          const SizedBox(height: 10),
          PaymentProgress(paid: o.paidAmount, due: o.due, percent: o.paidPercent),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final Order order;
  final bool busy;
  final ValueChanged<String> onChange;
  const _StatusCard({required this.order, required this.busy, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final statuses = context.watch<MetaProvider>().meta.orderStatuses;
    if (order.statusLocked) {
      return SectionCard(
        title: 'Status',
        child: Row(children: [
          const Icon(Icons.lock_outline, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              order.status == 'delivered'
                  ? 'Delivered — the status can no longer change.'
                  : 'The status of this order is locked.',
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        ]),
      );
    }
    return SectionCard(
      title: 'Change status',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in statuses)
            ChoiceChip(
              label: Text(s.label),
              selected: order.status == s.value,
              showCheckmark: false,
              avatar: Icon(StatusChip.iconFor(s.value) ?? Icons.circle_outlined,
                  size: 16,
                  color: order.status == s.value ? Colors.white : StatusChip.colorFor(s.value)),
              selectedColor: StatusChip.colorFor(s.value),
              labelStyle: TextStyle(
                color: order.status == s.value ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
              onSelected: busy ? null : (_) => onChange(s.value),
            ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final Order order;
  const _ItemsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SectionCard(
      title: 'Ornaments (${order.items.length})',
      child: Column(
        children: [
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) const Divider(height: 20),
            Builder(builder: (_) {
              final it = order.items[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(
                        it.karat == null ? it.ornamentName : '${it.ornamentName} · ${it.karat}',
                        style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(Fmt.money(it.lineTotal), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 2),
                  Text(it.weight.text, style: t.bodySmall),
                  Text(
                    '${Fmt.money(it.pricePerVori)}/vori · Gold ${Fmt.money(it.goldPrice)} · Making ${Fmt.money(it.makingCharge)}',
                    style: t.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final Order order;
  const _TotalsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    return SectionCard(
      title: 'Bill',
      child: Column(children: [
        InfoRow('Gold price', Fmt.money(o.subtotal)),
        InfoRow('Making charge', Fmt.money(o.makingCharge)),
        if (o.discount > 0) InfoRow('Discount', '- ${Fmt.money(o.discount)}'),
        const Divider(height: 16),
        InfoRow('Total', Fmt.money(o.totalAmount), bold: true),
        InfoRow('Paid', Fmt.money(o.paidAmount), color: AppColors.success),
        InfoRow('Due', Fmt.money(o.due), bold: true, color: o.due > 0 ? AppColors.danger : AppColors.success),
      ]),
    );
  }
}

