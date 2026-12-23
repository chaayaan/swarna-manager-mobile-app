import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/dashboard.dart';
import '../../models/order.dart';
import '../../models/sale.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_list.dart';
import '../../widgets/net_image.dart';
import '../../widgets/status_chip.dart';
import '../expenses/expense_form_screen.dart';
import '../expenses/expense_list_screen.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_form_screen.dart';
import '../sales/sale_detail_screen.dart';
import '../sales/sale_list_screen.dart';
import '../stock/stock_form_screen.dart';
import 'home_shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<DashboardProvider>();
      if (p.data == null) p.load();
    });
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DashboardProvider>();
    final auth = context.watch<AuthProvider>();
    final d = p.data;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => p.load(silent: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _Header(
                greeting: d?.greeting.isNotEmpty == true ? d!.greeting : 'Hello',
                name: auth.user?.name ?? '',
                shopName: auth.shop?.shopName ?? '',
                avatarUrl: auth.user?.profileImageUrl,
                initials: auth.user?.initials ?? '?',
                onAvatar: () => HomeShell.goTo(context, HomeShell.more),
              ),
              const SizedBox(height: 16),
              if (d == null && p.loading)
                const LoadingGrid()
              else if (d == null && p.error != null)
                ErrorView(error: p.error!, onRetry: p.load, compact: true)
              else if (d != null) ...[
                _DueBanner(stats: d.stats),
                const SizedBox(height: 12),
                _StatsGrid(
                  stats: d.stats,
                  onOrders: () => HomeShell.goTo(context, HomeShell.orders),
                  onStock: () => HomeShell.goTo(context, HomeShell.stock),
                  onSales: () => _push(const SaleListScreen()),
                  onExpenses: () => _push(const ExpenseListScreen()),
                ),
                const SizedBox(height: 16),
                _QuickActions(
                  onOrder: () => _push(const OrderFormScreen()),
                  onSale: () => HomeShell.goTo(context, HomeShell.sale),
                  onExpense: () => _push(const ExpenseFormScreen()),
                  onStock: () => _push(const StockFormScreen()),
                ),
                const SizedBox(height: 20),
                _SectionTitle('Recent orders',
                    onAll: () => HomeShell.goTo(context, HomeShell.orders)),
                if (d.recentOrders.isEmpty)
                  const _EmptyCard('No orders yet')
                else
                  ...d.recentOrders.take(5).map((o) => _RecentOrderTile(
                      order: o, onTap: () => _push(OrderDetailScreen(orderId: o.id)))),
                const SizedBox(height: 16),
                _SectionTitle('Recent sales', onAll: () => _push(const SaleListScreen())),
                if (d.recentSales.isEmpty)
                  const _EmptyCard('No sales yet')
                else
                  ...d.recentSales.take(5).map((s) => _RecentSaleTile(
                      sale: s, onTap: () => _push(SaleDetailScreen(saleId: s.id)))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String greeting;
  final String name;
  final String shopName;
  final String? avatarUrl;
  final String initials;
  final VoidCallback onAvatar;

  const _Header({
    required this.greeting,
    required this.name,
    required this.shopName,
    required this.avatarUrl,
    required this.initials,
    required this.onAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$greeting${name.isEmpty ? '' : ', ${name.split(' ').first}'} 👋',
                  style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              if (shopName.isNotEmpty)
                Text(shopName, style: t.bodyMedium?.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
        GestureDetector(
          onTap: onAvatar,
          child: AvatarImage(url: avatarUrl, initials: initials, radius: 22),
        ),
      ],
    );
  }
}

class _DueBanner extends StatelessWidget {
  final DashboardStats stats;
  const _DueBanner({required this.stats});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFFF7A35C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total due', style: t.bodyMedium?.copyWith(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(Fmt.money(stats.totalDue),
              style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text('Orders: ${Fmt.money(stats.orderDue)}',
                  style: t.bodySmall?.copyWith(color: Colors.white)),
            ),
            Expanded(
              child: Text('Sales: ${Fmt.money(stats.saleDue)}',
                  textAlign: TextAlign.right, style: t.bodySmall?.copyWith(color: Colors.white)),
            ),
          ]),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  final VoidCallback onOrders;
  final VoidCallback onStock;
  final VoidCallback onSales;
  final VoidCallback onExpenses;

  const _StatsGrid({
    required this.stats,
    required this.onOrders,
    required this.onStock,
    required this.onSales,
    required this.onExpenses,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _StatTile('Today\'s sales', Fmt.money(stats.todaySales), Icons.today_outlined,
          AppColors.success, onSales),
      _StatTile('Month sales', Fmt.money(stats.monthSales), Icons.trending_up,
          AppColors.info, onSales),
      _StatTile('Month orders', Fmt.integer(stats.monthOrders), Icons.receipt_long_outlined,
          AppColors.purple, onOrders),
      _StatTile('Month expense', Fmt.money(stats.monthExpense), Icons.account_balance_wallet_outlined,
          AppColors.danger, onExpenses),
      _StatTile('Month collection', Fmt.money(stats.monthCollection), Icons.savings_outlined,
          AppColors.gold, null),
      _StatTile('Total due', Fmt.money(stats.totalDue), Icons.pending_actions_outlined,
          AppColors.orange, null),
      _StatTile('Active orders', Fmt.integer(stats.activeOrders), Icons.hourglass_top_rounded,
          AppColors.warning, onOrders),
      _StatTile('Stock pieces', Fmt.integer(stats.stockPieces), Icons.inventory_2_outlined,
          AppColors.primary, onStock),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.55,
      children: tiles,
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatTile(this.label, this.value, this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: AppColors.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onOrder;
  final VoidCallback onSale;
  final VoidCallback onExpense;
  final VoidCallback onStock;

  const _QuickActions({
    required this.onOrder,
    required this.onSale,
    required this.onExpense,
    required this.onStock,
  });

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Text(label, style: Theme.of(context).textTheme.labelMedium),
              ]),
            ),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(children: [
          action(Icons.add_task, 'New order', onOrder),
          action(Icons.point_of_sale, 'New sale', onSale),
          action(Icons.add_card, 'Expense', onExpense),
          action(Icons.add_box_outlined, 'Add stock', onStock),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final VoidCallback onAll;
  const _SectionTitle(this.title, {required this.onAll});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Text(title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      TextButton(onPressed: onAll, child: const Text('See all')),
    ]);
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;
  const _EmptyCard(this.text);

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(child: Text(text, style: const TextStyle(color: AppColors.muted))),
        ),
      );
}

class _RecentOrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;
  const _RecentOrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
          title: Text(order.customerName, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${order.displayNo} · ${Fmt.ellipsis(order.itemNames, 40)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.money(order.totalAmount), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              StatusChip(order.status, dense: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentSaleTile extends StatelessWidget {
  final Sale sale;
  final VoidCallback onTap;
  const _RecentSaleTile({required this.sale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
          title: Text(sale.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${sale.displayNo} · ${Fmt.dateShort(sale.saleDate)} · ${sale.pcs} pcs',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.money(sale.totalAmount), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              StatusChip(sale.status, dense: true),
            ],
          ),
        ),
      ),
    );
  }
}
