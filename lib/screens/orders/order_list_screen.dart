import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../providers/meta_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/payment_progress.dart';
import '../../widgets/status_chip.dart';
import 'order_detail_screen.dart';
import 'order_form_screen.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<OrderProvider>().ensureLoaded());
  }

  void _new() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrderFormScreen()));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OrderProvider>();
    final filters = context.watch<MetaProvider>().meta.orderFilters;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'order_fab',
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(
                hint: 'Search customer, phone, order #', initial: p.query, onChanged: p.setQuery),
          ),
          FilterChips(
            options: [for (final f in filters) (value: f.value, label: f.label)],
            selected: p.filter,
            onSelected: p.setFilter,
          ),
          _SummaryBar(summary: p.summary),
          Expanded(
            child: PagedListView<Order>(
              items: p.items,
              loading: p.loading,
              loadingMore: p.loadingMore,
              hasMore: p.hasMore,
              error: p.error,
              onRefresh: p.refresh,
              onLoadMore: p.loadMore,
              empty: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders found',
                message: p.filter == 'all' && p.query.isEmpty
                    ? 'Custom-made ornament orders appear here.'
                    : 'Try another filter or search.',
                actionLabel: 'New order',
                onAction: _new,
              ),
              itemBuilder: (_, o, _) => OrderTile(order: o),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final OrderSummary summary;
  const _SummaryBar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: Row(children: [
        Text('${summary.count} orders', style: t?.copyWith(color: AppColors.muted)),
        const Spacer(),
        Text('Total ${Fmt.money(summary.total)}', style: t?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(width: 12),
        Text('Due ${Fmt.money(summary.due)}',
            style: t?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class OrderTile extends StatelessWidget {
  final Order order;
  const OrderTile({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text(o.displayNo, style: t.labelMedium?.copyWith(color: AppColors.muted)),
                if (o.isLocked) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.lock, size: 14, color: AppColors.success),
                ],
                const Spacer(),
                StatusChip(o.status, dense: true),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Text(o.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                Text(Fmt.money(o.totalAmount), style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 2),
              Text(
                o.itemNames.isEmpty ? '${o.itemCount} items' : o.itemNames,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (o.totalWeight.gram > 0) o.totalWeight.text,
                  if (o.deliveryDate != null) 'Delivery ${Fmt.dateShort(o.deliveryDate)}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              PaymentProgress(paid: o.paidAmount, due: o.due, percent: o.paidPercent),
            ],
          ),
        ),
      ),
    );
  }
}
