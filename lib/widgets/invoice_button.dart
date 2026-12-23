import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../invoice/invoice_pdf.dart';
import '../models/shop.dart';
import '../providers/auth_provider.dart';
import '../providers/meta_provider.dart';
import 'snack.dart';

/// App bar action: Print or Share the memo PDF.
class InvoiceButton extends StatefulWidget {
  final InvoiceData Function() data;
  final Shop? shop;
  const InvoiceButton({super.key, required this.data, this.shop});

  @override
  State<InvoiceButton> createState() => _InvoiceButtonState();
}

class _InvoiceButtonState extends State<InvoiceButton> {
  bool _busy = false;

  Future<void> _run(bool share) async {
    setState(() => _busy = true);
    try {
      final shop = widget.shop ?? context.read<AuthProvider>().shop;
      await InvoicePdf.printOrShare(widget.data(), shop, context.read<MetaProvider>().meta,
          share: share);
    } catch (e) {
      if (mounted) showError(context, 'Could not create the memo: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }
    return PopupMenuButton<bool>(
      tooltip: 'Print / Share memo',
      icon: const Icon(Icons.print_outlined),
      onSelected: _run,
      itemBuilder: (_) => const [
        PopupMenuItem(
            value: false,
            child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Print memo'))),
        PopupMenuItem(
            value: true,
            child: ListTile(leading: Icon(Icons.share_outlined), title: Text('Share PDF'))),
      ],
    );
  }
}
