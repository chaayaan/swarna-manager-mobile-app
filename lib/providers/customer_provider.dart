import '../core/api_exception.dart';
import '../models/customer.dart';
import '../models/pagination.dart';
import '../services/customer_service.dart';
import 'paged_provider.dart';

class CustomerProvider extends PagedProvider<Customer> {
  final CustomerService _service;
  CustomerProvider(this._service);

  @override
  Future<PagedResult<Customer>> fetchPage(int page) =>
      _service.list(q: query, page: page, per: PagedProvider.pageSize);

  Future<CustomerDetail> detail(int id) => _service.detail(id);

  /// Used by the customer picker in order / sale forms.
  Future<List<Customer>> search(String q) async {
    final res = await _service.list(q: q.trim(), page: 1, per: 30);
    return res.items;
  }

  Future<String> create(CustomerInput input) async {
    final r = await _service.create(input);
    refresh(silent: true);
    return r.message;
  }

  Future<String> update(int id, CustomerInput input) async {
    final r = await _service.update(id, input);
    items = [for (final c in items) c.id == id ? r.value : c];
    notifyListeners();
    return r.message;
  }

  Future<String> delete(int id) async {
    final msg = await _service.delete(id);
    items = items.where((c) => c.id != id).toList();
    notifyListeners();
    refresh(silent: true);
    return msg;
  }

  /// Orders and sales change customer dues / counts.
  void invalidate() {
    if (loaded) refresh(silent: true);
  }

  static String errorText(Object e) => e is ApiException ? e.fullMessage : e.toString();
}
