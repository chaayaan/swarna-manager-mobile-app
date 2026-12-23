import '../core/api_response.dart';

class Payment {
  final int id;
  final double amount;
  final String? payDate;
  final String? payMethod;
  final String? createdAt;

  const Payment({
    required this.id,
    required this.amount,
    this.payDate,
    this.payMethod,
    this.createdAt,
  });

  factory Payment.fromJson(Map<String, dynamic> m) => Payment(
        id: J.integer(m['id']),
        amount: J.dbl(m['amount']),
        payDate: J.strOrNull(m['pay_date']),
        payMethod: J.strOrNull(m['pay_method']),
        createdAt: J.strOrNull(m['created_at']),
      );
}

/// Body for adding a payment to an order or sale.
class PaymentInput {
  final double amount;
  final String payMethod;
  final String payDate;

  const PaymentInput({
    required this.amount,
    required this.payMethod,
    required this.payDate,
  });

  Map<String, dynamic> toJson() =>
      {'amount': amount, 'pay_method': payMethod, 'pay_date': payDate};
}
