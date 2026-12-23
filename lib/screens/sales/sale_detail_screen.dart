import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../invoice/invoice_pdf.dart';
import '../../models/sale.dart';
import '../../providers/sale_provider.dart';
import '../../services/sale_service.dart';
import '../../widgets/common.dart';
import '../../widgets/error_view.dart';
import '../../widgets/invoice_button.dart';
import '../../widgets/net_image.dart';
import '../../widgets/payment_progress.dart';
import '../../widgets/payment_sheet.dart';
import '../../widgets/payments_card.dart';
import '../../widgets/snack.dart';
import '../../widgets/status_chip.dart';
import 'sale_form_screen.dart';

class SaleDetailScreen extends StatefulWidget {
  final int saleId;
  final SaleWithShop? initial;
  const SaleDetailScreen({super.key, required this.saleId, this.initial});

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  late SaleWithShop? _data = widget.initial;
  Object? _error;
  bool _loading = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The create response may not carry payments; always fetch the full sale.
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await context.read<SaleProvider>().detail(widget.saleId);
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

  Future<void> _addPayment(Sale s) async {
    final input = await showPaymentSheet(context, due: s.due);
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await context
          .read<SaleProvider>()
          .addPayment(s.id, input, (m) => showSuccess(context, m));
      if (mounted) setState(() => _data = r);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Sale s) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => SaleFormScreen(sale: s)));
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final s = d?.sale;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(s == null ? 'Sale' : 'Sale ${s.displayNo}'),
        actions: [
          if (s != null && !s.isLocked)
            IconButton(onPressed: () => _edit(s), icon: const Icon(Icons.edit_outlined), tooltip: 'Edit'),
          if (s != null) InvoiceButton(data: () => InvoiceData.fromSale(s), shop: d!.shop),
        ],
        bottom: _busy || (_loading && s != null)
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      bottomNavigationBar: s != null && s.due > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _addPayment(s),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text('Add payment · Due ${Fmt.money(s.due)}'),
                ),
              ),
            )
          : null,
      body: s == null
          ? (_error == null
              ? const Center(child: CircularProgressIndicator())
              : ErrorView(error: _error!, onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (s.isLocked) ...[
                    const LockBanner('Fully paid — this sale is locked and cannot be edited.'),
                    const SizedBox(height: 12),
                  ],
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text(s.displayName,
                                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          ),
                          StatusChip(s.status),
                        ]),
                        const SizedBox(height: 8),
                        if (s.phone != null) InfoRow('Phone', s.phone!, icon: Icons.phone_outlined),
                        InfoRow('Sale date', Fmt.date(s.saleDate), icon: Icons.event_outlined),
                        InfoRow('Pieces', '${s.pcs}', icon: Icons.inventory_2_outlined),
                        if (s.totalWeight.gram > 0)
                          InfoRow('Total weight', s.totalWeight.text, icon: Icons.scale_outlined),
                        const SizedBox(height: 10),
                        PaymentProgress(paid: s.paidAmount, due: s.due, percent: s.paidPercent),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Items (${s.items.length})',
                    child: Column(children: [
                      for (var i = 0; i < s.items.length; i++) ...[
                        if (i > 0) const Divider(height: 20),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NetImage(url: s.items[i].imageUrl, size: 48),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  '${s.items[i].ornamentName}${s.items[i].karat == null ? '' : ' · ${s.items[i].karat}'} × ${s.items[i].quantity}',
                                  style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(s.items[i].weight.text, style: t.bodySmall),
                                Text(
                                  '${Fmt.money(s.items[i].pricePerVori)}/vori · Gold ${Fmt.money(s.items[i].goldPrice)} · Making ${Fmt.money(s.items[i].makingCharge)}',
                                  style: t.bodySmall?.copyWith(color: AppColors.muted),
                                ),
                              ]),
                            ),
                            const SizedBox(width: 8),
                            Text(Fmt.money(s.items[i].lineTotal),
                                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Bill',
                    child: Column(children: [
                      InfoRow('Gold price', Fmt.money(s.subtotal)),
                      InfoRow('Making charge', Fmt.money(s.makingCharge)),
                      if (s.discount > 0) InfoRow('Discount', '- ${Fmt.money(s.discount)}'),
                      const Divider(height: 16),
                      InfoRow('Total', Fmt.money(s.totalAmount), bold: true),
                      InfoRow('Paid', Fmt.money(s.paidAmount), color: AppColors.success),
                      InfoRow('Due', Fmt.money(s.due),
                          bold: true, color: s.due > 0 ? AppColors.danger : AppColors.success),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  PaymentsCard(payments: s.payments),
                  if (s.note != null && s.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SectionCard(title: 'Note', child: Text(s.note!)),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}
