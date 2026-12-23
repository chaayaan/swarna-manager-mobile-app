import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/stock_item.dart';
import '../../models/weight.dart';
import '../../providers/meta_provider.dart';
import '../../providers/stock_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/image_pick.dart';
import '../../widgets/net_image.dart';
import '../../widgets/snack.dart';
import '../../widgets/weight_input.dart';

/// Add or edit a ready-made stock item.
class StockFormScreen extends StatefulWidget {
  final StockItem? item;
  const StockFormScreen({super.key, this.item});

  @override
  State<StockFormScreen> createState() => _StockFormScreenState();
}

class _StockFormScreenState extends State<StockFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.ornamentName ?? '');
  late final _qty = TextEditingController(text: '${widget.item?.totalQuantity ?? 1}');
  final _addQty = TextEditingController();
  late String? _karat = widget.item?.karat;
  late Weight _weight = widget.item?.weight ?? Weight.zero;
  String? _imagePath;
  bool _removeImage = false;
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _addQty.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final max = context.read<MetaProvider>().meta.uploads.stockImageMax;
    final path = await pickImageFile(context, maxBytes: max);
    if (path != null) {
      setState(() {
        _imagePath = path;
        _removeImage = false;
      });
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    if (_weight.isZero) {
      showError(context, 'Enter the weight per piece');
      return;
    }
    final input = StockInput(
      ornamentName: _name.text.trim(),
      karat: _karat ?? '',
      weight: _weight,
      totalQuantity: int.tryParse(_qty.text) ?? 0,
      addQty: int.tryParse(_addQty.text) ?? 0,
      imagePath: _imagePath,
      removeImage: _removeImage,
    );
    setState(() => _saving = true);
    final p = context.read<StockProvider>();
    try {
      final msg = _isEdit ? await p.update(widget.item!.id, input) : await p.create(input);
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final item = widget.item!;
    if (item.saleQty > 0) {
      showError(context, 'This item has sales and cannot be deleted.');
      return;
    }
    final ok = await showConfirmDialog(context,
        title: 'Delete item?',
        message: 'Delete "${item.ornamentName}" from stock?',
        confirmText: 'Delete',
        destructive: true,
        icon: Icons.delete_outline);
    if (!ok || !mounted) return;
    try {
      final msg = await context.read<StockProvider>().delete(item.id);
      if (!mounted) return;
      showSuccess(context, msg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = context.watch<MetaProvider>().meta;
    final karats = [...meta.karats];
    if (_karat != null && _karat!.isNotEmpty && !karats.contains(_karat)) karats.add(_karat!);
    final item = widget.item;
    final sold = item?.saleQty ?? 0;
    final hasImage = _imagePath != null || (!_removeImage && item?.imageUrl != null);

    Widget image;
    if (_imagePath != null) {
      image = ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.file(File(_imagePath!), width: 120, height: 120, fit: BoxFit.cover),
      );
    } else {
      image = NetImage(
          url: _removeImage ? null : item?.imageUrl, size: 120, radius: 16, placeholder: Icons.add_a_photo_outlined);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit stock item' : 'Add stock item'),
        actions: [
          if (_isEdit)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline), tooltip: 'Delete'),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Column(children: [
                GestureDetector(onTap: _pickImage, child: image),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(hasImage ? 'Change photo' : 'Add photo'),
                  ),
                  if (hasImage)
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _imagePath = null;
                        _removeImage = item?.imageUrl != null;
                      }),
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Remove'),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        labelText: 'Ornament name *', prefixIcon: Icon(Icons.diamond_outlined)),
                    validator: (v) => requiredValidator(v, 'Ornament name'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: (_karat == null || _karat!.isEmpty) ? null : _karat,
                    decoration: const InputDecoration(
                        labelText: 'Karat', prefixIcon: Icon(Icons.workspace_premium_outlined)),
                    items: [
                      for (final k in karats) DropdownMenuItem(value: k, child: Text(k)),
                    ],
                    onChanged: (v) => setState(() => _karat = v),
                  ),
                  const SizedBox(height: 16),
                  WeightInput(
                    label: 'Weight per piece *',
                    initial: _weight,
                    maxVori: meta.maxVori,
                    maxAna: meta.maxAna,
                    maxRoti: meta.maxRoti,
                    maxPoint: meta.maxPoint,
                    onChanged: (w) => _weight = w,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Total quantity *',
                      prefixIcon: const Icon(Icons.numbers),
                      helperText: _isEdit ? 'Sold so far: $sold (total cannot go below this)' : null,
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null) return 'Quantity is required';
                      if (!_isEdit && n < 1) return 'At least 1';
                      if (n < sold) return 'Cannot be less than sold quantity ($sold)';
                      return null;
                    },
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addQty,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Add quantity (new pieces arrived)',
                        prefixIcon: Icon(Icons.add_box_outlined),
                        helperText: 'Added on top of the total quantity',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            BusyButton(
              label: _isEdit ? 'Save changes' : 'Add to stock',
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
