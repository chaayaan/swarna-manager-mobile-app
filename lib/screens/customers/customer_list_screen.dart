import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/customer.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/paged_list_view.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CustomerProvider>().ensureLoaded());
  }

  void _add() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const CustomerFormScreen()));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CustomerProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(
                hint: 'Search name, phone…', initial: p.query, onChanged: p.setQuery),
          ),
          if (p.pagination.total > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('${p.pagination.total} customers',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted)),
              ),
            ),
          Expanded(
            child: PagedListView<Customer>(
              items: p.items,
              loading: p.loading,
              loadingMore: p.loadingMore,
              hasMore: p.hasMore,
              error: p.error,
              onRefresh: p.refresh,
              onLoadMore: p.loadMore,
              empty: EmptyState(
                icon: Icons.people_outline,
                title: p.query.isEmpty ? 'No customers yet' : 'No match for "${p.query}"',
                message: p.query.isEmpty ? 'Customers you save appear here.' : null,
                actionLabel: p.query.isEmpty ? 'Add customer' : null,
                onAction: _add,
              ),
              itemBuilder: (_, c, _) => _CustomerTile(customer: c),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final Customer customer;
  const _CustomerTile({required this.customer});

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final t = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c.id))),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(c.initial,
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
        ),
        title: Text(c.customerName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          [c.phone ?? 'No phone', '${c.orderCount} orders', '${c.saleCount} sales'].join(' · '),
          style: t.bodySmall,
        ),
        trailing: c.due > 0
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Due', style: t.labelSmall?.copyWith(color: AppColors.muted)),
                  Text(Fmt.money(c.due),
                      style: t.bodyMedium?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600)),
                ],
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
