import '../core/api_response.dart';
import 'payment.dart';
import 'sale_item.dart';
import 'weight.dart';

class Sale {
  final int id;
  final int? customerId;
  final String customerName;
  final String? phone;
  final double subtotal;
  final double makingCharge;
  final double discount;
  final double totalAmount;
  final double paidAmount;
  final double due;
  final double paidPercent;
  final String status;
  final String? saleDate;
  final String? note;
  final bool isLocked;
  final String? createdAt;
  final String? updatedAt;
  final int pcs;
  final Weight totalWeight;
  final String itemNames;
  final List<SaleItem> items;
  final List<Payment> payments;

  const Sale({
    required this.id,
    this.customerId,
    this.customerName = '',
    this.phone,
    this.subtotal = 0,
    this.makingCharge = 0,
    this.discount = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.due = 0,
    this.paidPercent = 0,
    this.status = 'due',
    this.saleDate,
    this.note,
    this.isLocked = false,
    this.createdAt,
    this.updatedAt,
    this.pcs = 0,
    this.totalWeight = Weight.zero,
    this.itemNames = '',
    this.items = const [],
    this.payments = const [],
  });

  factory Sale.fromJson(Map<String, dynamic> m) {
    final total = J.dbl(m['total_amount']);
    final paid = J.dbl(m['paid_amount']);
    final due = m.containsKey('due') ? J.dbl(m['due']) : (total - paid);
    final percent = m.containsKey('paid_percent')
        ? J.dbl(m['paid_percent'])
        : (total > 0 ? (paid / total * 100).clamp(0, 100).toDouble() : 0.0);
    return Sale(
      id: J.integer(m['id']),
      customerId: J.intOrNull(m['customer_id']),
      customerName: J.str(m['customer_name']),
      phone: J.strOrNull(m['phone']),
      subtotal: J.dbl(m['subtotal']),
      makingCharge: J.dbl(m['making_charge']),
      discount: J.dbl(m['discount']),
      totalAmount: total,
      paidAmount: paid,
      due: due,
      paidPercent: percent,
      status: J.str(m['status'], due <= 0 && total > 0 ? 'paid' : 'due'),
      saleDate: J.strOrNull(m['sale_date']),
      note: J.strOrNull(m['note']),
      isLocked: J.boolean(m['is_locked']),
      createdAt: J.strOrNull(m['created_at']),
      updatedAt: J.strOrNull(m['updated_at']),
      pcs: J.integer(m['pcs']),
      totalWeight: Weight.fromJson(m['total_weight']),
      itemNames: J.str(m['item_names']),
      items: J.listOf(m['items'], SaleItem.fromJson),
      payments: J.listOf(m['payments'], Payment.fromJson),
    );
  }

  String get displayNo => '#${id.toString().padLeft(4, '0')}';
  String get displayName => customerName.trim().isEmpty ? 'Walk-in customer' : customerName;
}

class SaleSummary {
  final int count;
  final double total;
  final double paid;
  final double due;
  const SaleSummary({this.count = 0, this.total = 0, this.paid = 0, this.due = 0});

  factory SaleSummary.fromJson(dynamic json) {
    final m = J.map(json);
    return SaleSummary(
      count: J.integer(m['count']),
      total: J.dbl(m['total']),
      paid: J.dbl(m['paid']),
      due: J.dbl(m['due']),
    );
  }
}

/// Body for creating / updating a sale.
class SaleInput {
  final int? customerId;
  final bool saveCustomer;
  final String customerName;
  final String phone;
  final double discount;
  final double paidAmount;
  final String payMethod;
  final String saleDate;
  final String note;
  final List<SaleItemInput> items;

  const SaleInput({
    this.customerId,
    this.saveCustomer = false,
    this.customerName = '',
    this.phone = '',
    this.discount = 0,
    this.paidAmount = 0,
    this.payMethod = 'cash',
    required this.saleDate,
    this.note = '',
    required this.items,
  });

  Map<String, dynamic> toCreateJson() => {
        if (customerId != null) 'customer_id': customerId,
        'save_customer': saveCustomer,
        'customer_name': customerName,
        'phone': phone,
        'discount': discount,
        'paid_amount': paidAmount,
        'pay_method': payMethod,
        'sale_date': saleDate,
        'note': note,
        'items': items.map((e) => e.toJson()).toList(),
      };

  Map<String, dynamic> toUpdateJson() => {
        'customer_name': customerName,
        'phone': phone,
        'discount': discount,
        'sale_date': saleDate,
        'note': note,
        'items': items.map((e) => e.toJson()).toList(),
      };
}
