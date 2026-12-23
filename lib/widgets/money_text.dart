import 'package:flutter/material.dart';

import '../core/formatters.dart';

/// "৳ 1,23,456.00"
class MoneyText extends StatelessWidget {
  final num? amount;
  final TextStyle? style;
  final Color? color;
  final FontWeight? weight;
  final TextAlign? align;

  const MoneyText(this.amount, {super.key, this.style, this.color, this.weight, this.align});

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    return Text(
      Fmt.money(amount),
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: base?.copyWith(color: color, fontWeight: weight ?? FontWeight.w600),
    );
  }
}
