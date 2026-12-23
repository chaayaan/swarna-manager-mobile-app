import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/api_response.dart';
import '../../core/calc.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/sale.dart';
import '../../models/sale_item.dart';
import '../../models/stock_item.dart';
import '../../models/weight.dart';
import '../../providers/meta_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/stock_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/customer_picker.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/net_image.dart';
import '../../widgets/snack.dart';
import 'sale_detail_screen.dart';
import 'sale_list_screen.dart';
import 'stock_picker_sheet.dart';

/// New sale (also the "Sale" tab when [embedded]) or edit of an unlocked sale.
class SaleFormScreen extends StatefulWidget {
  final bool embedded;
  final Sale? sale;
  const SaleFormScreen({super.key, this.embedded = false, this.sale});

  @override
  State<SaleFormScreen> createState() => _SaleFormScreenState();
}

/// Form state of one sale line (a stock item + quantity + prices).
class _SaleRow {
  StockItem stock;
  final TextEditingController qty;
  final TextEditingController price;
  final TextEditingController making;

  _SaleRow(this.stock, {int qty = 1, double price = 0, double making = 0})
      : qty = TextEditingController(text: '$qty'),
        price = TextEditingController(text: Fmt.numText(price)),
        making = TextEditingController(text: Fmt.numText(making));

  int get quantity => int.tryParse(qty.text) ?? 0;

  /// Weight = stock weight per piece × quantity.
  Weight get weight => stock.weight.times(quantity < 1 ? 1 : quantity);

  LineCalc get calc => LineCalc(
      gram: weight.gram,
      pricePerVori: Fmt.parseNum(price.text),
      makingCharge: Fmt.parseNum(making.text));

  SaleItemInput toInput() => SaleItemInput(
        salesItemId: stock.id,
        quantity: quantity,
        pricePerVori: Fmt.parseNum(price.text),
        makingCharge: Fmt.parseNum(making.text),
      );

  void dispose() {
    qty.dispose();
    price.dispose();
    making.dispose();
  }
}

class _SaleFormScreenState extends State<SaleFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.sale?.customerName ?? '');
  late final _phone = TextEditingController(text: widget.sale?.phone ?? '');
  late final _discount = TextEditingController(text: Fmt.numText(widget.sale?.discount));
  final _paid = TextEditingController();
  late final _note = TextEditingController(text: widget.sale?.note ?? '');
  late int? _customerId = widget.sale?.customerId;
  bool _saveCustomer = false;
  late DateTime _date = J.date(widget.sale?.saleDate) ?? DateTime.now();
  String? _payMethod;
  final List<_SaleRow> _rows = [];
  List<StockItem> _available = [];
  bool _loadingStock = false;
  bool _saving = false;

  bool get _isEdit => widget.sale != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStock(initRows: true));
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _discount, _paid, _note]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// Loads sellable stock (`for_sale` while editing so this sale's own
  /// quantities count as available).
  Future<void> _loadStock({bool initRows = false}) async {
    setState(() => _loadingStock = true);
    try {
      final items = await context.read<StockProvider>().available(forSale: widget.sale?.id);
      if (!mounted) return;
      setState(() {
        _available = items;
        for (final r in _rows) {
          final fresh = _find(r.stock.id);
          if (fresh != null) r.stock = fresh;
        }
        if (initRows && _isEdit && _rows.isEmpty) {
          for (final i in widget.sale!.items) {
            _rows.add(_SaleRow(_find(i.salesItemId) ?? _fromSaleItem(i),
                qty: i.quantity, price: i.pricePerVori, making: i.makingCharge));
          }
        }
      });
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loadingStock = false);
    }
  }

  StockItem? _find(int id) {
    for (final s in _available) {
      if (s.id == id) return s;
    }
    return null;
  }

  StockItem _fromSaleItem(SaleItem i) {
    final perPiece = Weight.fromGram(i.quantity > 0 ? i.weight.gram / i.quantity : i.weight.gram);
    return StockItem(
      id: i.salesItemId,
      ornamentName: i.ornamentName,
      karat: i.karat,
      weight: perPiece,
      imageUrl: i.imageUrl,
      available: i.quantity,
      inStock: true,
    );
  }

  Future<void> _addItem() async {
    await _loadStock();
    if (!mounted) return;
    final picked = await showStockPicker(
      context,
      items: _available,
      exclude: _rows.map((r) => r.stock.id).toSet(),
    );
    if (picked == null) return;
    final lastPrice = _rows.isNotEmpty ? Fmt.parseNum(_rows.last.price.text) : 0.0;
    setState(() => _rows.add(_SaleRow(picked, price: lastPrice)));
  }

  void _removeRow(_SaleRow r) {
    setState(() => _rows.remove(r));
    WidgetsBinding.instance.addPostFrameCallback((_) => r.dispose());
  }

  TotalsCalc get _totals => TotalsCalc.of(_rows.map((r) => r.calc), Fmt.parseNum(_discount.text));

  void _resetForm() {
    final old = [..._rows];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
    _rows.clear();
    for (final c in [_name, _phone, _discount, _paid, _note]) {
      c.clear();
    }
    _customerId = null;
    _saveCustomer = false;
    _date = DateTime.now();
    _gen++;
  }

  /// Bumped after a successful create so every field rebuilds empty.
  int _gen = 0;

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_rows.isEmpty) {
      showError(context, 'Add at least one item from stock');
      return;
    }
    if (!_form.currentState!.validate()) return;
    final totals = _totals;
    final paid = Fmt.parseNum(_paid.text);
    if (!_isEdit && paid > totals.total + 0.001) {
      showError(context, 'Paid amount cannot exceed the total (${Fmt.money(totals.total)})');
      return;
    }
    final meta = context.read<MetaProvider>().meta;
    final input = SaleInput(
      customerId: _customerId,
      saveCustomer: _customerId == null && _saveCustomer && _name.text.trim().isNotEmpty,
      customerName: _name.text.trim(),
      phone: _phone.text.trim(),
      discount: Fmt.parseNum(_discount.text),
      paidAmount: paid,
      payMethod: _payMethod ?? (meta.payMethods.isEmpty ? 'cash' : meta.payMethods.first.value),
      saleDate: Fmt.apiDate(_date),
      note: _note.text.trim(),
      items: _rows.map((r) => r.toInput()).toList(),
    );
    setState(() => _saving = true);
    final p = context.read<SaleProvider>();
    final nav = Navigator.of(context);
    try {
      if (_isEdit) {
        await p.update(widget.sale!.id, input, (m) => showSuccess(context, m));
        if (mounted) nav.pop(true);
      } else {
        var msg = '';
        final r = await p.create(input, (m) => msg = m);
        if (!mounted) return;
        // Clear the form for the next sale; "View" opens the saved one.
        setState(_resetForm);
        _loadStock();
        showSuccess(
          context,
          msg.isEmpty ? 'Sale ${r.sale.displayNo} saved' : msg,
          actionLabel: 'View',
          onAction: () => nav.push(MaterialPageRoute(
              builder: (_) => SaleDetailScreen(saleId: r.sale.id, initial: r))),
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
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit sale ${widget.sale!.displayNo}' : 'New sale'),
        actions: [
          if (widget.embedded)
            IconButton(
              tooltip: 'Sales history',
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const SaleListScreen())),
            ),
        ],
        bottom: _loadingStock
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: Form(
        key: _form,
        child: RefreshIndicator(
          onRefresh: _loadStock,
          child: ListView(
            key: ValueKey(_gen),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(children: [
                Text('Items (${_rows.length})', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add from stock'),
                ),
              ]),
              const SizedBox(height: 8),
              if (_rows.isEmpty)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    onTap: _addItem,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: EmptyState(
                        icon: Icons.add_shopping_cart,
                        title: 'No items yet',
                        message: 'Tap to pick ready-made ornaments from stock.',
                      ),
                    ),
                  ),
                ),
              for (final r in _rows) ...[
                _SaleRowCard(
                  key: ObjectKey(r),
                  row: r,
                  onRemove: () => _removeRow(r),
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 4),
              CustomerFields(
                name: _name,
                phone: _phone,
                customerId: _customerId,
                saveCustomer: _saveCustomer,
                nameRequired: false,
                allowPick: !_isEdit,
                onPicked: (c) => setState(() {
                  _customerId = c.id;
                  _name.text = c.customerName;
                  _phone.text = c.phone ?? '';
                }),
                onUnlink: () => setState(() => _customerId = null),
                onSaveChanged: (v) => setState(() => _saveCustomer = v),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'Payment',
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
                        decoration: InputDecoration(
                          labelText: 'Paid now',
                          prefixText: '৳ ',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          suffixIcon: TextButton(
                            onPressed: () => setState(() => _paid.text = Fmt.numText(_totals.total)),
                            child: const Text('Full'),
                          ),
                        ),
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
                    ],
                    const SizedBox(height: 12),
                    DateField(
                      label: 'Sale date',
                      value: _date,
                      lastDate: DateTime.now(),
                      onChanged: (d) => setState(() => _date = d ?? DateTime.now()),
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
              SectionCard(
                title: 'Summary (preview)',
                child: Builder(builder: (_) {
                  final paid = _isEdit ? widget.sale!.paidAmount : Fmt.parseNum(_paid.text);
                  final due = totals.due(paid);
                  return Column(children: [
                    InfoRow('Gold price', Fmt.money(totals.gold)),
                    InfoRow('Making charge', Fmt.money(totals.making)),
                    InfoRow('Discount', '- ${Fmt.money(totals.discount)}'),
                    const Divider(height: 16),
                    InfoRow('Total', Fmt.money(totals.total), bold: true),
                    InfoRow('Paid', Fmt.money(paid), color: AppColors.success),
                    InfoRow('Due', Fmt.money(due),
                        bold: true, color: due > 0 ? AppColors.danger : AppColors.success),
                  ]);
                }),
              ),
              const SizedBox(height: 20),
              BusyButton(
                label: _isEdit ? 'Save changes' : 'Complete sale',
                busy: _saving,
                onPressed: _save,
                icon: Icons.check,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaleRowCard extends StatelessWidget {
  final _SaleRow row;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  const _SaleRowCard({super.key, required this.row, required this.onRemove, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final s = row.stock;
    final t = Theme.of(context).textTheme;
    final calc = row.calc;
    return SectionCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            NetImage(url: s.imageUrl, size: 48),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.karat == null ? s.ornamentName : '${s.ornamentName} · ${s.karat}',
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                Text('${row.weight.text} · ${s.available} available',
                    style: t.bodySmall?.copyWith(color: AppColors.muted)),
              ]),
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close, color: AppColors.danger),
              tooltip: 'Remove',
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            SizedBox(
              width: 72,
              child: TextFormField(
                controller: row.qty,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Qty'),
                validator: (v) {
                  final q = int.tryParse(v ?? '') ?? 0;
                  if (q < 1) return 'Min 1';
                  if (q > s.available) return 'Max ${s.available}';
                  return null;
                },
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: 8),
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
                decoration: const InputDecoration(labelText: 'Making', prefixText: '৳ '),
                onChanged: (_) => onChanged(),
              ),
            ),
          ]),
          const SizedBox(height: 8),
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
