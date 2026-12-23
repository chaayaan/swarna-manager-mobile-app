import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_response.dart';
import '../../core/calc.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../models/order_item.dart';
import '../../models/weight.dart';
import '../../providers/meta_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/customer_picker.dart';
import '../../widgets/snack.dart';
import '../../widgets/weight_input.dart';
import 'order_detail_screen.dart';

/// Create a new order, or edit one ([order] with items) that is not locked.
class OrderFormScreen extends StatefulWidget {
  final Order? order;
  const OrderFormScreen({super.key, this.order});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

/// Form state of one ornament row.
class _ItemRow {
  static int _seq = 0;
  final int id = _seq++;
  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController making;
  String? karat;
  Weight weight;

  _ItemRow({String name = '', double price = 0, double making = 0, this.karat, this.weight = Weight.zero})
      : name = TextEditingController(text: name),
        price = TextEditingController(text: Fmt.numText(price)),
        making = TextEditingController(text: Fmt.numText(making));

  factory _ItemRow.from(OrderItem i) => _ItemRow(
      name: i.ornamentName,
      price: i.pricePerVori,
      making: i.makingCharge,
      karat: i.karat,
      weight: i.weight);

  LineCalc get calc => LineCalc(
      gram: weight.gram,
      pricePerVori: Fmt.parseNum(price.text),
      makingCharge: Fmt.parseNum(making.text));

  OrderItemInput toInput() => OrderItemInput(
        ornamentName: name.text.trim(),
        karat: karat ?? '',
        weight: weight,
        pricePerVori: Fmt.parseNum(price.text),
        makingCharge: Fmt.parseNum(making.text),
      );

  void dispose() {
    name.dispose();
    price.dispose();
    making.dispose();
  }
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.order?.customerName ?? '');
  late final _phone = TextEditingController(text: widget.order?.phone ?? '');
  late final _address = TextEditingController(text: widget.order?.address ?? '');
  late final _discount = TextEditingController(text: Fmt.numText(widget.order?.discount));
  final _paid = TextEditingController();
  late final _note = TextEditingController(text: widget.order?.note ?? '');
  late int? _customerId = widget.order?.customerId;
  bool _saveCustomer = false;
  late DateTime? _delivery = J.date(widget.order?.deliveryDate);
  String _status = 'pending';
  String? _payMethod;
  late final List<_ItemRow> _rows;
  bool _saving = false;

  /// Bumped after a successful create so every field rebuilds empty.
  int _gen = 0;

  bool get _isEdit => widget.order != null;

  /// Clears the form for the next order (keeps the chosen pay method).
  void _resetForm() {
    final old = [..._rows];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
    _rows
      ..clear()
      ..add(_ItemRow());
    for (final c in [_name, _phone, _address, _discount, _paid, _note]) {
      c.clear();
    }
    _customerId = null;
    _saveCustomer = false;
    _delivery = null;
    _status = 'pending';
    _gen++;
  }

  @override
  void initState() {
    super.initState();
    final items = widget.order?.items ?? const [];
    _rows = items.isEmpty ? [_ItemRow()] : items.map(_ItemRow.from).toList();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _discount, _paid, _note]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  TotalsCalc get _totals =>
      TotalsCalc.of(_rows.map((r) => r.calc), Fmt.parseNum(_discount.text));

  void _addRow() => setState(() => _rows.add(_ItemRow(
      karat: _rows.isNotEmpty ? _rows.last.karat : null,
      price: _rows.isNotEmpty ? Fmt.parseNum(_rows.last.price.text) : 0)));

  void _removeRow(_ItemRow r) {
    if (_rows.length == 1) return;
    setState(() => _rows.remove(r));
    WidgetsBinding.instance.addPostFrameCallback((_) => r.dispose());
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    for (var i = 0; i < _rows.length; i++) {
      if (_rows[i].weight.isZero) {
        showError(context, 'Enter the weight of item ${i + 1}');
        return;
      }
    }
    final totals = _totals;
    final paid = Fmt.parseNum(_paid.text);
    if (!_isEdit && paid > totals.total + 0.001) {
      showError(context, 'Advance (${Fmt.money(paid)}) cannot exceed the total (${Fmt.money(totals.total)})');
      return;
    }
    final meta = context.read<MetaProvider>().meta;
    final input = OrderInput(
      customerId: _customerId,
      saveCustomer: _customerId == null && _saveCustomer,
      customerName: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      discount: Fmt.parseNum(_discount.text),
      paidAmount: paid,
      payMethod: _payMethod ?? (meta.payMethods.isEmpty ? 'cash' : meta.payMethods.first.value),
      status: _status,
      deliveryDate: _delivery == null ? null : Fmt.apiDate(_delivery!),
      note: _note.text.trim(),
      items: _rows.map((r) => r.toInput()).toList(),
    );
    setState(() => _saving = true);
    final p = context.read<OrderProvider>();
    final nav = Navigator.of(context);
    try {
      if (_isEdit) {
        await p.update(widget.order!.id, input, (m) => showSuccess(context, m));
        if (mounted) nav.pop(true);
      } else {
        var msg = '';
        final r = await p.create(input, (m) => msg = m);
        if (!mounted) return;
        setState(_resetForm);
        showSuccess(
          context,
          msg.isEmpty ? 'Order ${r.order.displayNo} saved' : msg,
          actionLabel: 'View',
          onAction: () => nav.push(MaterialPageRoute(
              builder: (_) => OrderDetailScreen(orderId: r.order.id, initial: r))),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = context.watch<MetaProvider>().meta;
    _payMethod ??= meta.payMethods.isEmpty ? 'cash' : meta.payMethods.first.value;
    final totals = _totals;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit order ${widget.order!.displayNo}' : 'New order')),
      body: Form(
        key: _form,
        child: ListView(
          key: ValueKey(_gen),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            CustomerFields(
              name: _name,
              phone: _phone,
              address: _address,
              customerId: _customerId,
              saveCustomer: _saveCustomer,
              allowPick: !_isEdit,
              onPicked: (c) => setState(() {
                _customerId = c.id;
                _name.text = c.customerName;
                _phone.text = c.phone ?? '';
                _address.text = c.address ?? '';
              }),
              onUnlink: () => setState(() => _customerId = null),
              onSaveChanged: (v) => setState(() => _saveCustomer = v),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Text('Ornaments (${_rows.length})',
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton.icon(onPressed: _addRow, icon: const Icon(Icons.add), label: const Text('Add item')),
            ]),
            const SizedBox(height: 4),
            for (var i = 0; i < _rows.length; i++) ...[
              _ItemCard(
                key: ValueKey(_rows[i].id),
                index: i,
                row: _rows[i],
                karats: meta.karats,
                canRemove: _rows.length > 1,
                onRemove: () => _removeRow(_rows[i]),
                onChanged: () => setState(() {}),
                maxVori: meta.maxVori,
                maxAna: meta.maxAna,
                maxRoti: meta.maxRoti,
                maxPoint: meta.maxPoint,
              ),
              const SizedBox(height: 12),
            ],
            SectionCard(
              title: 'Payment & delivery',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _discount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    decoration: const InputDecoration(
                        labelText: 'Discount', prefixText: '৳ ', prefixIcon: Icon(Icons.discount_outlined)),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (!_isEdit) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _paid,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                      decoration: const InputDecoration(
                          labelText: 'Advance paid', prefixText: '৳ ', prefixIcon: Icon(Icons.payments_outlined)),
                      validator: (v) => Fmt.parseNum(v) > _totals.total + 0.001
                          ? 'Cannot exceed total (${Fmt.money(_totals.total)})'
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (Fmt.parseNum(_paid.text) > 0) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, children: [
                        for (final m in meta.payMethods)
                          ChoiceChip(
                            label: Text(m.label),
                            selected: _payMethod == m.value,
                            onSelected: (_) => setState(() => _payMethod = m.value),
                          ),
                      ]),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                          labelText: 'Status', prefixIcon: Icon(Icons.flag_outlined)),
                      items: [
                        for (final s in meta.orderStatuses.where(
                            (s) => s.value != 'delivered' && s.value != 'cancelled'))
                          DropdownMenuItem(value: s.value, child: Text(s.label)),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? 'pending'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  DateField(
                    label: 'Delivery date',
                    value: _delivery,
                    clearable: true,
                    onChanged: (d) => setState(() => _delivery = d),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Note', prefixIcon: Icon(Icons.notes_outlined)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _TotalsCard(totals: totals, paid: _isEdit ? widget.order!.paidAmount : Fmt.parseNum(_paid.text)),
            const SizedBox(height: 20),
            BusyButton(
              label: _isEdit ? 'Save changes' : 'Create order',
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

class _ItemCard extends StatelessWidget {
  final int index;
  final _ItemRow row;
  final List<String> karats;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;
  final int maxVori, maxAna, maxRoti, maxPoint;

  const _ItemCard({
    super.key,
    required this.index,
    required this.row,
    required this.karats,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
    required this.maxVori,
    required this.maxAna,
    required this.maxRoti,
    required this.maxPoint,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final list = [...karats];
    if (row.karat != null && row.karat!.isNotEmpty && !list.contains(row.karat)) list.add(row.karat!);
    final calc = row.calc;
    return SectionCard(
      title: 'Item ${index + 1}',
      trailing: canRemove
          ? IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.close, color: AppColors.danger),
              tooltip: 'Remove item',
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: row.name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Ornament *'),
                validator: (v) => requiredValidator(v, 'Ornament name'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                initialValue: (row.karat == null || row.karat!.isEmpty) ? null : row.karat,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Karat'),
                items: [for (final k in list) DropdownMenuItem(value: k, child: Text(k))],
                onChanged: (v) {
                  row.karat = v;
                  onChanged();
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          WeightInput(
            initial: row.weight,
            maxVori: maxVori,
            maxAna: maxAna,
            maxRoti: maxRoti,
            maxPoint: maxPoint,
            onChanged: (w) {
              row.weight = w;
              onChanged();
            },
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: row.price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(labelText: 'Price / Vori *', prefixText: '৳ '),
                validator: (v) => Fmt.parseNum(v) <= 0 ? 'Required' : null,
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: row.making,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(labelText: 'Making charge', prefixText: '৳ '),
                onChanged: (_) => onChanged(),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text('Gold ${Fmt.money(calc.goldPrice)}', style: t.bodySmall),
            const Spacer(),
            Text('Line total ', style: t.bodySmall),
            Text(Fmt.money(calc.lineTotal), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final TotalsCalc totals;
  final double paid;
  const _TotalsCard({required this.totals, required this.paid});

  @override
  Widget build(BuildContext context) {
    final due = totals.due(paid);
    return SectionCard(
      title: 'Summary (preview)',
      child: Column(children: [
        InfoRow('Gold price', Fmt.money(totals.gold)),
        InfoRow('Making charge', Fmt.money(totals.making)),
        InfoRow('Discount', '- ${Fmt.money(totals.discount)}'),
        const Divider(height: 16),
        InfoRow('Total', Fmt.money(totals.total), bold: true),
        InfoRow('Paid', Fmt.money(paid), color: AppColors.success),
        InfoRow('Due', Fmt.money(due), bold: true, color: due > 0 ? AppColors.danger : AppColors.success),
      ]),
    );
  }
}
