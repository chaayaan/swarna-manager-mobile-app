import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/payment.dart';
import '../providers/meta_provider.dart';
import 'common.dart';

/// Payment history list for order and sale details.
class PaymentsCard extends StatelessWidget {
  final List<Payment> payments;
  const PaymentsCard({super.key, required this.payments});

  @override
  Widget build(BuildContext context) {
    final meta = context.watch<MetaProvider>().meta;
    final t = Theme.of(context).textTheme;
    return SectionCard(
      title: 'Payments (${payments.length})',
      child: payments.isEmpty
          ? const Text('No payments yet', style: TextStyle(color: AppColors.muted))
          : Column(
              children: [
                for (final p in payments)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.success.withValues(alpha: 0.12),
                        child: const Icon(Icons.payments_outlined, size: 18, color: AppColors.success),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(meta.payMethodLabel(p.payMethod), style: t.bodyMedium),
                          Text(Fmt.date(p.payDate ?? p.createdAt),
                              style: t.bodySmall?.copyWith(color: AppColors.muted)),
                        ]),
                      ),
                      Text(Fmt.money(p.amount),
                          style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.success)),
                    ]),
                  ),
              ],
            ),
    );
  }
}
