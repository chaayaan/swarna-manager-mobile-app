import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/order.dart';
import '../models/pagination.dart';
import '../models/payment.dart';
import '../models/shop.dart';

class OrderPage {
  final List<Order> items;
  final Pagination pagination;
  final OrderSummary summary;
  const OrderPage(this.items, this.pagination, this.summary);
}

/// An order together with the shop (used for the invoice).
class OrderWithShop {
  final Order order;
  final Shop? shop;
  const OrderWithShop(this.order, this.shop);

  factory OrderWithShop.fromMap(Map<String, dynamic> m) =>
      OrderWithShop(Order.fromJson(J.map(m['order'])), Shop.maybe(m['shop']));
}

class OrderService {
  final ApiClient api;
  OrderService(this.api);

  Future<OrderPage> list({
    String filter = 'all',
    String q = '',
    int page = 1,
    int per = 20,
  }) async {
    final m = (await api.get('orders.php',
            query: {'f': filter, 'q': q, 'p': page, 'per': per}))
        .map;
    return OrderPage(
      J.listOf(m['items'], Order.fromJson),
      Pagination.fromJson(m['pagination']),
      OrderSummary.fromJson(m['summary']),
    );
  }

  Future<OrderWithShop> detail(int id) async =>
      OrderWithShop.fromMap((await api.get('orders.php', query: {'id': id})).map);

  Future<Saved<OrderWithShop>> create(OrderInput input) async {
    final r = await api.post('orders.php', data: input.toCreateJson());
    return Saved(OrderWithShop.fromMap(r.map), r.message);
  }

  Future<Saved<OrderWithShop>> update(int id, OrderInput input) async {
    final r = await api.put('orders.php', query: {'id': id}, data: input.toUpdateJson());
    return Saved(OrderWithShop.fromMap(r.map), r.message);
  }

  Future<Saved<OrderWithShop>> changeStatus(int id, String status) async {
    final r = await api.post('order_status.php', data: {'id': id, 'status': status});
    return Saved(OrderWithShop.fromMap(r.map), r.message);
  }

  Future<List<Payment>> payments(int orderId) async {
    final m = (await api.get('order_payments.php', query: {'order_id': orderId})).map;
    return J.listOf(m['payments'], Payment.fromJson);
  }

  Future<Saved<OrderWithShop>> addPayment(int orderId, PaymentInput input) async {
    final r = await api.post('order_payments.php',
        data: {'order_id': orderId, ...input.toJson()});
    return Saved(OrderWithShop.fromMap(r.map), r.message);
  }
}
