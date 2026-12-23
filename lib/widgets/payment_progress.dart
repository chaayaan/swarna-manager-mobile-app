import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';

/// Paid % bar with "Paid ৳ x · Due ৳ y" below.
class PaymentProgress extends StatelessWidget {
  final double paid;
  final double due;
  final double percent;
  final bool showAmounts;

  const PaymentProgress({
    super.key,
    required this.paid,
    required this.due,
    required this.percent,
    this.showAmounts = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = (percent / 100).clamp(0.0, 1.0);
    final color = p >= 1
        ? AppColors.success
        : (p > 0 ? AppColors.orange : AppColors.danger);
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: p,
            minHeight: 6,
            color: color,
            backgroundColor: Colors.grey.shade200,
          ),
        ),
        if (showAmounts) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Paid ${Fmt.money(paid)}', style: small?.copyWith(color: AppColors.success)),
              const Spacer(),
              Text('${percent.round()}%', style: small?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('Due ${Fmt.money(due)}',
                  style: small?.copyWith(color: due > 0 ? AppColors.danger : AppColors.muted)),
            ],
          ),
        ],
      ],
    );
  }
}
