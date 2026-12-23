import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/payment.dart';
import '../providers/meta_provider.dart';
import 'common.dart';

/// Bottom sheet to record a payment. Amount must be > 0 and ≤ [due].
Future<PaymentInput?> showPaymentSheet(BuildContext context, {required double due}) {
  return showModalBottomSheet<PaymentInput>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PaymentSheet(due: due),
  );
}

class _PaymentSheet extends StatefulWidget {
  final double due;
  const _PaymentSheet({required this.due});

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: Fmt.numText(widget.due));
  DateTime _date = DateTime.now();
  String? _method;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final methods = context.read<MetaProvider>().meta.payMethods;
    Navigator.pop(
      context,
      PaymentInput(
        amount: Fmt.parseNum(_amount.text),
        payMethod: _method ?? (methods.isEmpty ? 'cash' : methods.first.value),
        payDate: Fmt.apiDate(_date),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final methods = context.watch<MetaProvider>().meta.payMethods;
    _method ??= methods.isEmpty ? 'cash' : methods.first.value;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add payment', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Due: ${Fmt.money(widget.due)}', style: t.bodyMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(labelText: 'Amount', prefixText: '৳ '),
              validator: (v) {
                final a = Fmt.parseNum(v);
                if (a <= 0) return 'Enter an amount';
                if (a > widget.due + 0.001) return 'Cannot exceed due (${Fmt.money(widget.due)})';
                return null;
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in methods)
                  ChoiceChip(
                    label: Text(m.label),
                    selected: _method == m.value,
                    onSelected: (_) => setState(() => _method = m.value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DateField(
              label: 'Payment date',
              value: _date,
              lastDate: DateTime.now(),
              onChanged: (d) => setState(() => _date = d ?? DateTime.now()),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Save payment'),
            ),
          ],
        ),
      ),
    );
  }
}
