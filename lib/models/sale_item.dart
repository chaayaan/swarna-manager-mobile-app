import '../core/api_response.dart';
import 'weight.dart';

class SaleItem {
  final int id;
  final int salesItemId;
  final String ornamentName;
  final String? karat;
  final int quantity;
  final Weight weight;
  final double pricePerVori;
  final double goldPrice;
  final double makingCharge;
  final double lineTotal;
  final String? imageUrl;

  const SaleItem({
    required this.id,
    required this.salesItemId,
    required this.ornamentName,
    this.karat,
    this.quantity = 1,
    this.weight = Weight.zero,
    this.pricePerVori = 0,
    this.goldPrice = 0,
    this.makingCharge = 0,
    this.lineTotal = 0,
    this.imageUrl,
  });

  factory SaleItem.fromJson(Map<String, dynamic> m) => SaleItem(
        id: J.integer(m['id']),
        salesItemId: J.integer(m['sales_item_id']),
        ornamentName: J.str(m['ornament_name']),
        karat: J.strOrNull(m['karat']),
        quantity: J.integer(m['quantity'], 1),
        weight: Weight.fromJson(m['weight']),
        pricePerVori: J.dbl(m['price_per_vori']),
        goldPrice: J.dbl(m['gold_price']),
        makingCharge: J.dbl(m['making_charge']),
        lineTotal: J.dbl(m['line_total']),
        imageUrl: J.strOrNull(m['image_url']),
      );
}

/// One line in the sale form.
class SaleItemInput {
  final int salesItemId;
  final int quantity;
  final double pricePerVori;
  final double makingCharge;

  const SaleItemInput({
    required this.salesItemId,
    required this.quantity,
    required this.pricePerVori,
    required this.makingCharge,
  });

  Map<String, dynamic> toJson() => {
        'sales_item_id': salesItemId,
        'quantity': quantity,
        'price_per_vori': pricePerVori,
        'making_charge': makingCharge,
      };
}
