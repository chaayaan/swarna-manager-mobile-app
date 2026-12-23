import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final bool compact;

  const ErrorView({super.key, required this.error, this.onRetry, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isNetwork = error is ApiException && (error as ApiException).isNetwork;
    final msg = error is ApiException ? (error as ApiException).fullMessage : error.toString();
    final t = Theme.of(context).textTheme;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isNetwork ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
            size: compact ? 32 : 56, color: AppColors.danger.withValues(alpha: 0.8)),
        const SizedBox(height: 12),
        Text(msg, textAlign: TextAlign.center, style: t.bodyMedium),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ],
    );
    if (compact) {
      return Padding(padding: const EdgeInsets.all(16), child: content);
    }
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.hasBoundedHeight ? c.maxHeight : 0),
          child: Center(child: Padding(padding: const EdgeInsets.all(32), child: content)),
        ),
      ),
    );
  }
}
