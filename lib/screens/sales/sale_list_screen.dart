import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_response.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/sale.dart';
import '../../providers/meta_provider.dart';
import '../../providers/sale_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/payment_progress.dart';
import '../../widgets/status_chip.dart';
import 'sale_detail_screen.dart';
import 'sale_form_screen.dart';

/// Sales history.
class SaleListScreen extends StatefulWidget {
  const SaleListScreen({super.key});

  @override
  State<SaleListScreen> createState() => _SaleListScreenState();
}

class _SaleListScreenState extends State<SaleListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<SaleProvider>().ensureLoaded());
  }

  Future<void> _pickRange(SaleProvider p) async {
    final now = DateTime.now();
    final from = J.date(p.from);
    final to = J.date(p.to);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
      initialDateRange: from != null && to != null ? DateTimeRange(start: from, end: to) : null,
    );
    if (range != null) p.setRange(Fmt.apiDate(range.start), Fmt.apiDate(range.end));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SaleProvider>();
    final filters = context.watch<MetaProvider>().meta.saleFilters;
    final hasRange = p.from != null || p.to != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales history'),
        actions: [
          IconButton(
            tooltip: 'Date range',
            onPressed: () => _pickRange(p),
            icon: Icon(hasRange ? Icons.date_range : Icons.date_range_outlined,
                color: hasRange ? AppColors.primary : null),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'sale_fab',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const SaleFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New sale'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(hint: 'Search customer, phone, item…', initial: p.query, onChanged: p.setQuery),
          ),
          FilterChips(
            options: [for (final f in filters) (value: f.value, label: f.label)],
            selected: p.filter,
            onSelected: p.setFilter,
          ),
          if (hasRange)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: const Icon(Icons.date_range, size: 18),
                  label: Text('${Fmt.date(p.from)} – ${Fmt.date(p.to)}'),
                  onDeleted: () => p.setRange(null, null),
                ),
              ),
            ),
          _SummaryBar(summary: p.summary),
          Expanded(
            child: PagedListView<Sale>(
              items: p.items,
              loading: p.loading,
              loadingMore: p.loadingMore,
              hasMore: p.hasMore,
              error: p.error,
              onRefresh: p.refresh,
              onLoadMore: p.loadMore,
              empty: const EmptyState(
                icon: Icons.point_of_sale_outlined,
                title: 'No sales found',
                message: 'Sales of ready-made stock appear here.',
              ),
              itemBuilder: (_, s, _) => SaleTile(sale: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final SaleSummary summary;
  const _SummaryBar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: Row(children: [
        Text('${summary.count} sales', style: t?.copyWith(color: AppColors.muted)),
        const Spacer(),
        Text('Total ${Fmt.money(summary.total)}', style: t?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(width: 12),
        Text('Due ${Fmt.money(summary.due)}',
            style: t?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class SaleTile extends StatelessWidget {
  final Sale sale;
  const SaleTile({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final s = sale;
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => SaleDetailScreen(saleId: s.id))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text('${s.displayNo} · ${Fmt.date(s.saleDate)}',
                    style: t.labelMedium?.copyWith(color: AppColors.muted)),
                if (s.isLocked) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.lock, size: 14, color: AppColors.success),
                ],
                const Spacer(),
                StatusChip(s.status, dense: true),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Text(s.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                Text(Fmt.money(s.totalAmount), style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 2),
              Text('${s.pcs} pcs · ${s.itemNames}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
              const SizedBox(height: 10),
              PaymentProgress(paid: s.paidAmount, due: s.due, percent: s.paidPercent),
            ],
          ),
        ),
      ),
    );
  }
}
