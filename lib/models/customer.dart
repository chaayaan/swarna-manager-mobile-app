import '../core/api_response.dart';

class Customer {
  final int id;
  final String customerName;
  final String? phone;
  final String? address;
  final String? nid;
  final String? email;
  final int orderCount;
  final int saleCount;
  final double due;
  final String? createdAt;
  final String? updatedAt;

  const Customer({
    required this.id,
    required this.customerName,
    this.phone,
    this.address,
    this.nid,
    this.email,
    this.orderCount = 0,
    this.saleCount = 0,
    this.due = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory Customer.fromJson(Map<String, dynamic> m) => Customer(
        id: J.integer(m['id']),
        customerName: J.str(m['customer_name']),
        phone: J.strOrNull(m['phone']),
        address: J.strOrNull(m['address']),
        nid: J.strOrNull(m['nid']),
        email: J.strOrNull(m['email']),
        orderCount: J.integer(m['order_count']),
        saleCount: J.integer(m['sale_count']),
        due: J.dbl(m['due']),
        createdAt: J.strOrNull(m['created_at']),
        updatedAt: J.strOrNull(m['updated_at']),
      );

  String get initial =>
      customerName.trim().isEmpty ? '?' : customerName.trim()[0].toUpperCase();
}

/// Body for create / update.
class CustomerInput {
  final String customerName;
  final String phone;
  final String address;
  final String nid;
  final String email;

  const CustomerInput({
    required this.customerName,
    this.phone = '',
    this.address = '',
    this.nid = '',
    this.email = '',
  });

  Map<String, dynamic> toJson() => {
        'customer_name': customerName,
        'phone': phone,
        'address': address,
        'nid': nid,
        'email': email,
      };
}
