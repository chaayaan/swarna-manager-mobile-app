import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Colored pill for order / sale / payment statuses.
class StatusChip extends StatelessWidget {
  final String status;
  final String? label;
  final bool dense;

  const StatusChip(this.status, {super.key, this.label, this.dense = false});

  static Color colorFor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppColors.warning;
      case 'processing':
        return AppColors.info;
      case 'ready':
        return AppColors.purple;
      case 'delivered':
      case 'paid':
      case 'in':
        return AppColors.success;
      case 'partial':
        return AppColors.orange;
      case 'due':
      case 'cancelled':
      case 'out':
      case 'expired':
        return AppColors.danger;
      default:
        return AppColors.muted;
    }
  }

  static IconData? iconFor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.schedule;
      case 'processing':
        return Icons.build_circle_outlined;
      case 'ready':
        return Icons.inventory_2_outlined;
      case 'delivered':
        return Icons.local_shipping_outlined;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'paid':
        return Icons.check_circle_outline;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    final text = label ??
        (status.isEmpty ? '—' : status[0].toUpperCase() + status.substring(1));
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: dense ? 11 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
