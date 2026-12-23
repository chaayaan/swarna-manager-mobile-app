import '../core/api_response.dart';
import 'order_item.dart';
import 'payment.dart';
import 'weight.dart';

class Order {
  final int id;
  final int? customerId;
  final String customerName;
  final String? phone;
  final String? address;
  final double subtotal;
  final double makingCharge;
  final double discount;
  final double totalAmount;
  final double paidAmount;
  final double due;
  final double paidPercent;
  final String paymentStatus;
  final String status;
  final String? deliveryDate;
  final String? note;
  final bool isLocked;
  final bool statusLocked;
  final String? createdAt;
  final String? updatedAt;
  final int itemCount;
  final Weight totalWeight;
  final String itemNames;
  final List<OrderItem> items;
  final List<Payment> payments;

  const Order({
    required this.id,
    this.customerId,
    this.customerName = '',
    this.phone,
    this.address,
    this.subtotal = 0,
    this.makingCharge = 0,
    this.discount = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.due = 0,
    this.paidPercent = 0,
    this.paymentStatus = 'due',
    this.status = 'pending',
    this.deliveryDate,
    this.note,
    this.isLocked = false,
    this.statusLocked = false,
    this.createdAt,
    this.updatedAt,
    this.itemCount = 0,
    this.totalWeight = Weight.zero,
    this.itemNames = '',
    this.items = const [],
    this.payments = const [],
  });

  factory Order.fromJson(Map<String, dynamic> m) {
    final total = J.dbl(m['total_amount']);
    final paid = J.dbl(m['paid_amount']);
    final due = m.containsKey('due') ? J.dbl(m['due']) : (total - paid);
    final percent = m.containsKey('paid_percent')
        ? J.dbl(m['paid_percent'])
        : (total > 0 ? (paid / total * 100).clamp(0, 100).toDouble() : 0.0);
    final status = J.str(m['status'], 'pending');
    return Order(
      id: J.integer(m['id']),
      customerId: J.intOrNull(m['customer_id']),
      customerName: J.str(m['customer_name']),
      phone: J.strOrNull(m['phone']),
      address: J.strOrNull(m['address']),
      subtotal: J.dbl(m['subtotal']),
      makingCharge: J.dbl(m['making_charge']),
      discount: J.dbl(m['discount']),
      totalAmount: total,
      paidAmount: paid,
      due: due,
      paidPercent: percent,
      paymentStatus: J.str(m['payment_status'],
          due <= 0 && total > 0 ? 'paid' : (paid > 0 ? 'partial' : 'due')),
      status: status,
      deliveryDate: J.strOrNull(m['delivery_date']),
      note: J.strOrNull(m['note']),
      isLocked: J.boolean(m['is_locked']),
      statusLocked: J.boolean(m['status_locked'], status == 'delivered'),
      createdAt: J.strOrNull(m['created_at']),
      updatedAt: J.strOrNull(m['updated_at']),
      itemCount: J.integer(m['item_count']),
      totalWeight: Weight.fromJson(m['total_weight']),
      itemNames: J.str(m['item_names']),
      items: J.listOf(m['items'], OrderItem.fromJson),
      payments: J.listOf(m['payments'], Payment.fromJson),
    );
  }

  String get displayNo => '#${id.toString().padLeft(4, '0')}';
}

/// Summary block of the orders list.
class OrderSummary {
  final int count;
  final double total;
  final double due;
  const OrderSummary({this.count = 0, this.total = 0, this.due = 0});

  factory OrderSummary.fromJson(dynamic json) {
    final m = J.map(json);
    return OrderSummary(
      count: J.integer(m['count']),
      total: J.dbl(m['total']),
      due: J.dbl(m['due']),
    );
  }
}

/// Body for creating / updating an order.
class OrderInput {
  final int? customerId;
  final bool saveCustomer;
  final String customerName;
  final String phone;
  final String address;
  final double discount;
  final double paidAmount;
  final String payMethod;
  final String status;
  final String? deliveryDate;
  final String note;
  final List<OrderItemInput> items;

  const OrderInput({
    this.customerId,
    this.saveCustomer = false,
    required this.customerName,
    this.phone = '',
    this.address = '',
    this.discount = 0,
    this.paidAmount = 0,
    this.payMethod = 'cash',
    this.status = 'pending',
    this.deliveryDate,
    this.note = '',
    required this.items,
  });

  Map<String, dynamic> toCreateJson() => {
        if (customerId != null) 'customer_id': customerId,
        'save_customer': saveCustomer,
        'customer_name': customerName,
        'phone': phone,
        'address': address,
        'discount': discount,
        'paid_amount': paidAmount,
        'pay_method': payMethod,
        'status': status,
        'delivery_date': deliveryDate,
        'note': note,
        'items': items.map((e) => e.toJson()).toList(),
      };

  Map<String, dynamic> toUpdateJson() => {
        'customer_name': customerName,
        'phone': phone,
        'address': address,
        'discount': discount,
        'delivery_date': deliveryDate,
        'note': note,
        'items': items.map((e) => e.toJson()).toList(),
      };
}
