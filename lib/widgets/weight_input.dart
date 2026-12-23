import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/weight.dart';
import '../models/weight.dart';

/// Four boxes (Vori / Ana / Roti / Point) with a live "= 12.345 g".
class WeightInput extends StatefulWidget {
  final Weight initial;
  final ValueChanged<Weight> onChanged;
  final String label;
  final bool enabled;
  final int maxVori;
  final int maxAna;
  final int maxRoti;
  final int maxPoint;

  const WeightInput({
    super.key,
    this.initial = Weight.zero,
    required this.onChanged,
    this.label = 'Weight',
    this.enabled = true,
    this.maxVori = WeightMath.maxVori,
    this.maxAna = WeightMath.maxAna,
    this.maxRoti = WeightMath.maxRoti,
    this.maxPoint = WeightMath.maxPoint,
  });

  @override
  State<WeightInput> createState() => _WeightInputState();
}

class _WeightInputState extends State<WeightInput> {
  late final List<TextEditingController> _c;

  @override
  void initState() {
    super.initState();
    final w = widget.initial;
    _c = [w.vori, w.ana, w.roti, w.point]
        .map((v) => TextEditingController(text: v == 0 ? '' : '$v'))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  int _v(int i) => int.tryParse(_c[i].text) ?? 0;

  Weight get _weight => Weight.fromParts(_v(0), _v(1), _v(2), _v(3));

  void _changed() {
    setState(() {});
    widget.onChanged(_weight);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final labels = ['Vori', 'Ana', 'Roti', 'Point'];
    final maxes = [widget.maxVori, widget.maxAna, widget.maxRoti, widget.maxPoint];
    final w = _weight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: t.labelLarge?.copyWith(color: Colors.black54)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _c[i],
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textInputAction: i < 3 ? TextInputAction.next : TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _MaxValueFormatter(maxes[i]),
                  ],
                  decoration: InputDecoration(
                    labelText: labels[i],
                    hintText: '0',
                    helperText: '≤ ${maxes[i]}',
                    helperStyle: const TextStyle(fontSize: 10),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                  onChanged: (_) => _changed(),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.scale_outlined, size: 18, color: AppColors.gold),
              const SizedBox(width: 8),
              Expanded(child: Text(w.partsText, style: t.bodySmall)),
              Text('= ${w.gram.toStringAsFixed(3)} g',
                  style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rejects input above [max].
class _MaxValueFormatter extends TextInputFormatter {
  final int max;
  _MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue;
    final v = int.tryParse(newValue.text);
    if (v == null || v > max) return oldValue;
    return newValue;
  }
}
