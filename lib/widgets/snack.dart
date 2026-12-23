import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';

/// Shows the server's success message, optionally with an action button
/// (e.g. "View" to open the record that was just saved).
void showSuccess(BuildContext context, String message,
    {String? actionLabel, VoidCallback? onAction}) {
  if (!context.mounted) return;
  if (message.trim().isEmpty) {
    if (actionLabel == null) return;
    message = 'Saved';
  }
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    duration: Duration(seconds: actionLabel == null ? 4 : 6),
    action: actionLabel == null || onAction == null
        ? null
        : SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction),
    content: Row(children: [
      const Icon(Icons.check_circle, color: Colors.white, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ]),
    backgroundColor: AppColors.success,
  ));
}

/// Shows an error; VALIDATION errors are listed one per line.
void showError(BuildContext context, Object error,
    {String? actionLabel, VoidCallback? onAction}) {
  if (!context.mounted) return;
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  String title;
  List<String> lines = const [];
  if (error is ApiException) {
    title = error.message;
    lines = error.errors.where((e) => e != error.message).toList();
  } else {
    title = error.toString();
  }
  final hasAction = actionLabel != null && onAction != null;
  m.showSnackBar(SnackBar(
    duration: Duration(seconds: (hasAction ? 6 : 3) + lines.length),
    backgroundColor: AppColors.danger,
    action: hasAction
        ? SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction)
        : null,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('• $l'),
          ),
      ],
    ),
  ));
}

void showInfo(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
