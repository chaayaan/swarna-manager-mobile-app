import '../core/api_response.dart';
import 'weight.dart';

class StockItem {
  final int id;
  final String ornamentName;
  final String? karat;
  final Weight weight; // per piece
  final String? imageUrl;
  final int totalQuantity;
  final int saleQty;
  final int available;
  final bool inStock;
  final String? createdAt;
  final String? updatedAt;

  const StockItem({
    required this.id,
    required this.ornamentName,
    this.karat,
    this.weight = Weight.zero,
    this.imageUrl,
    this.totalQuantity = 0,
    this.saleQty = 0,
    this.available = 0,
    this.inStock = false,
    this.createdAt,
    this.updatedAt,
  });

  factory StockItem.fromJson(Map<String, dynamic> m) {
    final total = J.integer(m['total_quantity']);
    final sold = J.integer(m['sale_qty']);
    final available = m.containsKey('available') ? J.integer(m['available']) : total - sold;
    return StockItem(
      id: J.integer(m['id']),
      ornamentName: J.str(m['ornament_name']),
      karat: J.strOrNull(m['karat']),
      weight: Weight.fromJson(m['weight']),
      imageUrl: J.strOrNull(m['image_url']),
      totalQuantity: total,
      saleQty: sold,
      available: available,
      inStock: m.containsKey('in_stock') ? J.boolean(m['in_stock']) : available > 0,
      createdAt: J.strOrNull(m['created_at']),
      updatedAt: J.strOrNull(m['updated_at']),
    );
  }
}

class StockTotals {
  final int pieces;
  final Weight weight;
  const StockTotals({this.pieces = 0, this.weight = Weight.zero});

  factory StockTotals.fromJson(dynamic json) {
    final m = J.map(json);
    return StockTotals(pieces: J.integer(m['pieces']), weight: Weight.fromJson(m['weight']));
  }
}

/// Body for creating / updating a stock item.
class StockInput {
  final String ornamentName;
  final String karat;
  final Weight weight;
  final int totalQuantity;
  final int addQty;
  final String? imagePath;
  final bool removeImage;

  const StockInput({
    required this.ornamentName,
    required this.karat,
    required this.weight,
    required this.totalQuantity,
    this.addQty = 0,
    this.imagePath,
    this.removeImage = false,
  });

  Map<String, dynamic> toFields({required bool isEdit}) => {
        'ornament_name': ornamentName,
        'karat': karat,
        ...weight.toFlat(),
        'total_quantity': totalQuantity,
        if (isEdit && addQty > 0) 'add_qty': addQty,
        if (isEdit && removeImage) 'remove_image': 1,
      };
}
