import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/stock_item.dart';
import '../../providers/meta_provider.dart';
import '../../providers/stock_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_list.dart';
import '../../widgets/net_image.dart';
import 'stock_form_screen.dart';

class StockListScreen extends StatefulWidget {
  const StockListScreen({super.key});

  @override
  State<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends State<StockListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<StockProvider>().ensureLoaded());
  }

  void _open([StockItem? item]) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => StockFormScreen(item: item)));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StockProvider>();
    final filters = context.watch<MetaProvider>().meta.stockFilters;
    return Scaffold(
      appBar: AppBar(title: const Text('Stock')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'stock_fab',
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(hint: 'Search ornament…', initial: p.query, onChanged: p.setQuery),
          ),
          FilterChips(
            options: [for (final f in filters) (value: f.value, label: f.label)],
            selected: p.filter,
            onSelected: p.setFilter,
          ),
          const SizedBox(height: 8),
          _TotalsBar(totals: p.totals, count: p.items.length),
          Expanded(child: _body(p)),
        ],
      ),
    );
  }

  Widget _body(StockProvider p) {
    if (p.loading && p.items.isEmpty) return const LoadingList();
    if (p.error != null && p.items.isEmpty) {
      return RefreshIndicator(
          onRefresh: p.refresh, child: ErrorView(error: p.error!, onRetry: p.refresh));
    }
    if (p.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: p.refresh,
        child: ScrollableEmpty(
          child: EmptyState(
            icon: Icons.inventory_2_outlined,
            title: p.query.isEmpty ? 'No stock items' : 'No match for "${p.query}"',
            message: 'Ready-made ornaments you add here can be sold from the Sale tab.',
            actionLabel: 'Add item',
            onAction: () => _open(),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: p.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: p.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _StockTile(item: p.items[i], onTap: () => _open(p.items[i])),
      ),
    );
  }
}

class _TotalsBar extends StatelessWidget {
  final StockTotals totals;
  final int count;
  const _TotalsBar({required this.totals, required this.count});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.inventory_outlined, size: 20, color: AppColors.gold),
        const SizedBox(width: 8),
        Text('${Fmt.integer(totals.pieces)} pcs', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(totals.weight.text,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall),
        ),
      ]),
    );
  }
}

class _StockTile extends StatelessWidget {
  final StockItem item;
  final VoidCallback onTap;
  const _StockTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = item.available > 0 ? AppColors.success : AppColors.danger;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              NetImage(url: item.imageUrl, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(item.ornamentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                      if (item.karat != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(item.karat!,
                              style: t.labelSmall?.copyWith(
                                  color: const Color(0xFF8A6A12), fontWeight: FontWeight.w700)),
                        ),
                    ]),
                    const SizedBox(height: 4),
                    Text(item.weight.text, style: t.bodySmall),
                    const SizedBox(height: 6),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.available > 0 ? '${item.available} available' : 'Out of stock',
                          style: t.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Total ${item.totalQuantity} · Sold ${item.saleQty}',
                          style: t.labelSmall?.copyWith(color: AppColors.muted)),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
