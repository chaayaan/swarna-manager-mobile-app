import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_response.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/meta_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/snack.dart';

/// Add or edit an expense; quick-pick chips come from `meta.expense_quick`.
class ExpenseFormScreen extends StatefulWidget {
  final Expense? expense;
  const ExpenseFormScreen({super.key, this.expense});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _details = TextEditingController(text: widget.expense?.expenseDetails ?? '');
  late final _amount = TextEditingController(text: Fmt.numText(widget.expense?.amount));
  late DateTime _date = J.date(widget.expense?.expenseDate) ?? DateTime.now();
  bool _saving = false;

  /// Bumped after a successful create so every field rebuilds empty.
  int _gen = 0;

  bool get _isEdit => widget.expense != null;

  @override
  void dispose() {
    _details.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final input = ExpenseInput(
      expenseDetails: _details.text.trim(),
      amount: Fmt.parseNum(_amount.text),
      expenseDate: Fmt.apiDate(_date),
    );
    setState(() => _saving = true);
    final p = context.read<ExpenseProvider>();
    try {
      final msg = _isEdit ? await p.update(widget.expense!.id, input) : await p.create(input);
      if (!mounted) return;
      showSuccess(context, msg);
      if (_isEdit) {
        Navigator.of(context).pop(true);
      } else {
        // Ready for the next expense; keep the date (often the same day).
        setState(() {
          _details.clear();
          _amount.clear();
          _gen++;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(context,
        title: 'Delete expense?',
        message: 'This cannot be undone.',
        confirmText: 'Delete',
        destructive: true,
        icon: Icons.delete_outline);
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<ExpenseProvider>().delete(widget.expense!.id);
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quick = context.watch<MetaProvider>().meta.expenseQuick;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit expense' : 'Add expense'),
        actions: [
          if (_isEdit)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline), tooltip: 'Delete'),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          key: ValueKey(_gen),
          padding: const EdgeInsets.all(16),
          children: [
            if (quick.isNotEmpty) ...[
              Text('Quick pick', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final q in quick)
                    ActionChip(
                      label: Text(q.label),
                      onPressed: () => setState(() {
                        _details.text = q.label;
                        if (q.amount != null && q.amount! > 0) {
                          _amount.text = Fmt.numText(q.amount);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            SectionCard(
              child: Column(children: [
                TextFormField(
                  controller: _details,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Details *', prefixIcon: Icon(Icons.description_outlined)),
                  validator: (v) => requiredValidator(v, 'Details'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  decoration: const InputDecoration(
                      labelText: 'Amount *', prefixText: '৳ ', prefixIcon: Icon(Icons.payments_outlined)),
                  validator: (v) => Fmt.parseNum(v) <= 0 ? 'Enter an amount' : null,
                ),
                const SizedBox(height: 12),
                DateField(
                  label: 'Date',
                  value: _date,
                  lastDate: DateTime.now(),
                  onChanged: (d) => setState(() => _date = d ?? DateTime.now()),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            BusyButton(
              label: _isEdit ? 'Save changes' : 'Add expense',
              busy: _saving,
              onPressed: _save,
              icon: Icons.check,
            ),
          ],
        ),
      ),
    );
  }
}
