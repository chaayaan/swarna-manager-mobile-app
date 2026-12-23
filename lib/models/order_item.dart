import '../core/api_response.dart';
import 'weight.dart';

class OrderItem {
  final int id;
  final String ornamentName;
  final String? karat;
  final Weight weight;
  final double pricePerVori;
  final double goldPrice;
  final double makingCharge;
  final double lineTotal;

  const OrderItem({
    required this.id,
    required this.ornamentName,
    this.karat,
    this.weight = Weight.zero,
    this.pricePerVori = 0,
    this.goldPrice = 0,
    this.makingCharge = 0,
    this.lineTotal = 0,
  });

  factory OrderItem.fromJson(Map<String, dynamic> m) => OrderItem(
        id: J.integer(m['id']),
        ornamentName: J.str(m['ornament_name']),
        karat: J.strOrNull(m['karat']),
        weight: Weight.fromJson(m['weight']),
        pricePerVori: J.dbl(m['price_per_vori']),
        goldPrice: J.dbl(m['gold_price']),
        makingCharge: J.dbl(m['making_charge']),
        lineTotal: J.dbl(m['line_total']),
      );
}

/// One ornament row in the order form.
class OrderItemInput {
  final String ornamentName;
  final String karat;
  final Weight weight;
  final double pricePerVori;
  final double makingCharge;

  const OrderItemInput({
    required this.ornamentName,
    required this.karat,
    required this.weight,
    required this.pricePerVori,
    required this.makingCharge,
  });

  Map<String, dynamic> toJson() => {
        'ornament_name': ornamentName,
        'karat': karat,
        'weight': weight.toJson(),
        'price_per_vori': pricePerVori,
        'making_charge': makingCharge,
      };
}
