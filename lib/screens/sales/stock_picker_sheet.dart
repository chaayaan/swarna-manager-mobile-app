import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/stock_item.dart';
import '../../widgets/common.dart';
import '../../widgets/net_image.dart';

/// Lets the user pick one sellable stock item. [items] come from
/// `GET stock.php?available=1`; [exclude] are ids already on the sale.
Future<StockItem?> showStockPicker(
  BuildContext context, {
  required List<StockItem> items,
  required Set<int> exclude,
}) {
  return showModalBottomSheet<StockItem>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _StockPicker(items: items, exclude: exclude),
  );
}

class _StockPicker extends StatefulWidget {
  final List<StockItem> items;
  final Set<int> exclude;
  const _StockPicker({required this.items, required this.exclude});

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = widget.items
        .where((s) => !widget.exclude.contains(s.id) && s.available > 0)
        .where((s) =>
            q.isEmpty ||
            s.ornamentName.toLowerCase().contains(q) ||
            (s.karat ?? '').toLowerCase().contains(q))
        .toList();
    final t = Theme.of(context).textTheme;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SearchField(hint: 'Search stock…', onChanged: (v) => setState(() => _q = v.trim())),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No available stock items'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(indent: 84),
                    itemBuilder: (_, i) {
                      final s = list[i];
                      return ListTile(
                        onTap: () => Navigator.pop(context, s),
                        leading: NetImage(url: s.imageUrl, size: 52),
                        title: Text(
                          s.karat == null ? s.ornamentName : '${s.ornamentName} · ${s.karat}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(s.weight.text, style: t.bodySmall),
                        trailing: Text('${s.available} left',
                            style: t.labelMedium?.copyWith(color: AppColors.success)),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
