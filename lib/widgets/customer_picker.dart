import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/customer.dart';
import '../providers/customer_provider.dart';
import 'common.dart';
import 'error_view.dart';

/// Search sheet that returns an existing customer.
Future<Customer?> showCustomerPicker(BuildContext context) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _CustomerPickerSheet(),
  );
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet();

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  Timer? _debounce;
  List<Customer> _items = [];
  bool _loading = true;
  ApiException? _error;
  int _req = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String q) async {
    final req = ++_req;
    setState(() => _loading = true);
    try {
      final items = await context.read<CustomerProvider>().search(q);
      if (!mounted || req != _req) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || req != _req) return;
      setState(() => _error = e);
    } finally {
      if (mounted && req == _req) setState(() => _loading = false);
    }
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(q));
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.75;
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SearchField(hint: 'Search name or phone', onChanged: _onChanged),
            ),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _error != null && _items.isEmpty
                  ? ErrorView(error: _error!, onRetry: () => _search(''), compact: true)
                  : _items.isEmpty && !_loading
                      ? const Center(child: Text('No customers found'))
                      : ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const Divider(indent: 72),
                          itemBuilder: (_, i) {
                            final c = _items[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                                child: Text(c.initial, style: const TextStyle(color: AppColors.primary)),
                              ),
                              title: Text(c.customerName),
                              subtitle: Text(c.phone ?? 'No phone'),
                              trailing: c.due > 0
                                  ? Text('Due ${Fmt.money(c.due)}',
                                      style: const TextStyle(color: AppColors.danger, fontSize: 12))
                                  : null,
                              onTap: () => Navigator.pop(context, c),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Customer block for order / sale forms: pick an existing customer or type
/// a name/phone and tick "Save as customer".
class CustomerFields extends StatelessWidget {
  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController? address;
  final int? customerId;
  final bool saveCustomer;
  final bool nameRequired;
  final bool allowPick;
  final ValueChanged<Customer> onPicked;
  final VoidCallback onUnlink;
  final ValueChanged<bool> onSaveChanged;

  const CustomerFields({
    super.key,
    required this.name,
    required this.phone,
    this.address,
    required this.customerId,
    required this.saveCustomer,
    required this.onPicked,
    required this.onUnlink,
    required this.onSaveChanged,
    this.nameRequired = true,
    this.allowPick = true,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Customer',
      trailing: allowPick
          ? TextButton.icon(
              onPressed: () async {
                final c = await showCustomerPicker(context);
                if (c != null) onPicked(c);
              },
              icon: const Icon(Icons.person_search_outlined, size: 18),
              label: const Text('Pick'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (customerId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: const Icon(Icons.link, size: 18),
                  label: Text('Saved customer #$customerId'),
                  onDeleted: allowPick ? onUnlink : null,
                ),
              ),
            ),
          TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: nameRequired ? 'Customer name *' : 'Customer name',
              prefixIcon: const Icon(Icons.person_outline),
            ),
            validator: nameRequired ? (v) => requiredValidator(v, 'Customer name') : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
                labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
          ),
          if (address != null) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: address,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Address', prefixIcon: Icon(Icons.location_on_outlined)),
            ),
          ],
          if (customerId == null && allowPick)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: saveCustomer,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Save as customer'),
              onChanged: (v) => onSaveChanged(v ?? false),
            ),
        ],
      ),
    );
  }
}
