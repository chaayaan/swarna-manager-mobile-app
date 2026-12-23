import '../models/pagination.dart';
import '../models/payment.dart';
import '../models/sale.dart';
import '../services/sale_service.dart';
import 'customer_provider.dart';
import 'dashboard_provider.dart';
import 'paged_provider.dart';
import 'stock_provider.dart';

class SaleProvider extends PagedProvider<Sale> {
  final SaleService _service;
  SaleProvider(this._service);

  DashboardProvider? _dashboard;
  CustomerProvider? _customers;
  StockProvider? _stock;
  void attach(DashboardProvider d, CustomerProvider c, StockProvider s) {
    _dashboard = d;
    _customers = c;
    _stock = s;
  }

  String filter = 'all';
  String? from;
  String? to;
  SaleSummary summary = const SaleSummary();

  @override
  Future<PagedResult<Sale>> fetchPage(int page) async {
    final res = await _service.list(
      filter: filter,
      q: query,
      from: from,
      to: to,
      page: page,
      per: PagedProvider.pageSize,
    );
    if (page == 1) summary = res.summary;
    return PagedResult(res.items, res.pagination);
  }

  void setFilter(String f) {
    if (f == filter) return;
    filter = f;
    refresh();
  }

  void setRange(String? fromDate, String? toDate) {
    from = fromDate;
    to = toDate;
    refresh();
  }

  Future<SaleWithShop> detail(int id) => _service.detail(id);

  Future<List<Payment>> payments(int saleId) => _service.payments(saleId);

  Future<SaleWithShop> create(SaleInput input, void Function(String) onMessage) async {
    final r = await _service.create(input);
    onMessage(r.message);
    _afterWrite(stockChanged: true);
    return r.value;
  }

  Future<SaleWithShop> update(int id, SaleInput input, void Function(String) onMessage) async {
    final r = await _service.update(id, input);
    onMessage(r.message);
    _replace(r.value.sale);
    _afterWrite(stockChanged: true);
    return r.value;
  }

  Future<SaleWithShop> addPayment(int id, PaymentInput input, void Function(String) onMessage) async {
    final r = await _service.addPayment(id, input);
    onMessage(r.message);
    _replace(r.value.sale);
    _afterWrite();
    return r.value;
  }

  void _replace(Sale s) {
    items = [for (final x in items) x.id == s.id ? s : x];
    notifyListeners();
  }

  void _afterWrite({bool stockChanged = false}) {
    if (loaded) refresh(silent: true);
    _dashboard?.invalidate();
    _customers?.invalidate();
    if (stockChanged) _stock?.invalidate();
  }

  @override
  void resetExtra() {
    filter = 'all';
    from = null;
    to = null;
    summary = const SaleSummary();
  }
}
