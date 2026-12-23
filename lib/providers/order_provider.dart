import '../models/order.dart';
import '../models/pagination.dart';
import '../models/payment.dart';
import '../services/order_service.dart';
import 'customer_provider.dart';
import 'dashboard_provider.dart';
import 'paged_provider.dart';

class OrderProvider extends PagedProvider<Order> {
  final OrderService _service;
  OrderProvider(this._service);

  DashboardProvider? _dashboard;
  CustomerProvider? _customers;
  void attach(DashboardProvider d, CustomerProvider c) {
    _dashboard = d;
    _customers = c;
  }

  String filter = 'all';
  OrderSummary summary = const OrderSummary();

  @override
  Future<PagedResult<Order>> fetchPage(int page) async {
    final res = await _service.list(
        filter: filter, q: query, page: page, per: PagedProvider.pageSize);
    if (page == 1) summary = res.summary;
    return PagedResult(res.items, res.pagination);
  }

  void setFilter(String f) {
    if (f == filter) return;
    filter = f;
    refresh();
  }

  Future<OrderWithShop> detail(int id) => _service.detail(id);

  Future<List<Payment>> payments(int orderId) => _service.payments(orderId);

  Future<OrderWithShop> create(OrderInput input, void Function(String) onMessage) async {
    final r = await _service.create(input);
    onMessage(r.message);
    _afterWrite(customerChanged: true);
    return r.value;
  }

  Future<OrderWithShop> update(int id, OrderInput input, void Function(String) onMessage) async {
    final r = await _service.update(id, input);
    onMessage(r.message);
    _replace(r.value.order);
    _afterWrite(customerChanged: true);
    return r.value;
  }

  Future<OrderWithShop> changeStatus(int id, String status, void Function(String) onMessage) async {
    final r = await _service.changeStatus(id, status);
    onMessage(r.message);
    _replace(r.value.order);
    _afterWrite();
    return r.value;
  }

  Future<OrderWithShop> addPayment(int id, PaymentInput input, void Function(String) onMessage) async {
    final r = await _service.addPayment(id, input);
    onMessage(r.message);
    _replace(r.value.order);
    _afterWrite(customerChanged: true);
    return r.value;
  }

  void _replace(Order o) {
    items = [for (final x in items) x.id == o.id ? o : x];
    notifyListeners();
  }

  void _afterWrite({bool customerChanged = false}) {
    if (loaded) refresh(silent: true);
    _dashboard?.invalidate();
    if (customerChanged) _customers?.invalidate();
  }

  @override
  void resetExtra() {
    filter = 'all';
    summary = const OrderSummary();
  }
}
