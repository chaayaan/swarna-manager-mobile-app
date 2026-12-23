import 'weight.dart';

/// Live preview maths for order / sale forms. The server recalculates and is
/// the source of truth.
class LineCalc {
  final double gram;
  final double pricePerVori;
  final double makingCharge;

  const LineCalc({required this.gram, required this.pricePerVori, required this.makingCharge});

  /// gram / 11.664 × price per vori, rounded to 2 decimals.
  double get goldPrice => WeightMath.goldPrice(gram, pricePerVori);

  double get lineTotal => WeightMath.round2(goldPrice + makingCharge);
}

class TotalsCalc {
  final double gold;
  final double making;
  final double discount;

  const TotalsCalc({required this.gold, required this.making, required this.discount});

  factory TotalsCalc.of(Iterable<LineCalc> lines, double discount) {
    var gold = 0.0;
    var making = 0.0;
    for (final l in lines) {
      gold += l.goldPrice;
      making += l.makingCharge;
    }
    return TotalsCalc(
        gold: WeightMath.round2(gold), making: WeightMath.round2(making), discount: discount);
  }

  /// Σ gold + Σ making − discount, never below 0.
  double get total {
    final t = gold + making - discount;
    return t < 0 ? 0 : WeightMath.round2(t);
  }

  double due(double paid) {
    final d = total - paid;
    return WeightMath.round2(d);
  }
}
