import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_list.dart';
import '../../widgets/snack.dart';
import 'expense_form_screen.dart';

/// Month view of expenses, grouped by day.
class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<ExpenseProvider>();
      if (p.data == null) p.load();
    });
  }

  void _open([Expense? e]) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ExpenseFormScreen(expense: e)));

  Future<void> _delete(Expense e) async {
    final ok = await showConfirmDialog(context,
        title: 'Delete expense?',
        message: '${e.expenseDetails} · ${Fmt.money(e.amount)}',
        confirmText: 'Delete',
        destructive: true,
        icon: Icons.delete_outline);
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<ExpenseProvider>().delete(e.id);
      if (mounted) showSuccess(context, msg);
    } catch (err) {
      if (mounted) showError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: Column(
        children: [
          _MonthHeader(provider: p),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SearchField(hint: 'Search expenses…', initial: p.query, onChanged: p.setQuery),
          ),
          Expanded(child: _body(p)),
        ],
      ),
    );
  }

  Widget _body(ExpenseProvider p) {
    final d = p.data;
    if (d == null && p.loading) return const LoadingList();
    if (d == null && p.error != null) {
      return RefreshIndicator(onRefresh: p.load, child: ErrorView(error: p.error!, onRetry: p.load));
    }
    if (d == null || d.days.isEmpty) {
      return RefreshIndicator(
        onRefresh: p.load,
        child: ScrollableEmpty(
          child: EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No expenses in ${Fmt.monthYear(p.month)}',
            actionLabel: 'Add expense',
            onAction: () => _open(),
          ),
        ),
      );
    }
    final t = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: () => p.load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          for (final day in d.days) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
              child: Row(children: [
                Text(Fmt.date(day.date), style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                Text(Fmt.weekday(day.date), style: t.bodySmall?.copyWith(color: AppColors.muted)),
                const Spacer(),
                Text(Fmt.money(day.total),
                    style: t.titleSmall?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600)),
              ]),
            ),
            Card(
              child: Column(children: [
                for (var i = 0; i < day.items.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    onTap: () => _open(day.items[i]),
                    onLongPress: () => _delete(day.items[i]),
                    title: Text(day.items[i].expenseDetails),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(Fmt.money(day.items[i].amount),
                          style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.muted),
                        onPressed: () => _delete(day.items[i]),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final ExpenseProvider provider;
  const _MonthHeader({required this.provider});

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final d = p.data;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFF7A35C)]),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(children: [
        IconButton(
          onPressed: p.previousMonth,
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          tooltip: 'Previous month',
        ),
        Expanded(
          child: Column(children: [
            Text(d?.monthName.isNotEmpty == true ? d!.monthName : Fmt.monthYear(p.month),
                style: t.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(Fmt.money(d?.total ?? 0),
                style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
            Text('${d?.count ?? 0} expenses', style: t.bodySmall?.copyWith(color: Colors.white70)),
          ]),
        ),
        IconButton(
          onPressed: p.isCurrentMonth ? null : p.nextMonth,
          icon: Icon(Icons.chevron_right, color: p.isCurrentMonth ? Colors.white38 : Colors.white),
          tooltip: 'Next month',
        ),
      ]),
    );
  }
}
