import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/snack.dart';

/// Create or edit a customer. Pops `true` when saved.
class CustomerFormScreen extends StatefulWidget {
  final Customer? customer;
  const CustomerFormScreen({super.key, this.customer});

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.customer?.customerName ?? '');
  late final _phone = TextEditingController(text: widget.customer?.phone ?? '');
  late final _address = TextEditingController(text: widget.customer?.address ?? '');
  late final _nid = TextEditingController(text: widget.customer?.nid ?? '');
  late final _email = TextEditingController(text: widget.customer?.email ?? '');
  bool _saving = false;

  bool get _isEdit => widget.customer != null;

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _nid, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final input = CustomerInput(
      customerName: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      nid: _nid.text.trim(),
      email: _email.text.trim(),
    );
    setState(() => _saving = true);
    final p = context.read<CustomerProvider>();
    try {
      final msg = _isEdit ? await p.update(widget.customer!.id, input) : await p.create(input);
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit customer' : 'New customer')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Name *', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => requiredValidator(v, 'Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Address', prefixIcon: Icon(Icons.location_on_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nid,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'NID', prefixIcon: Icon(Icons.badge_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            BusyButton(
                label: _isEdit ? 'Save changes' : 'Add customer',
                busy: _saving,
                onPressed: _save,
                icon: Icons.check),
          ],
        ),
      ),
    );
  }
}
