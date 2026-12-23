import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/pagination.dart';
import '../models/sale.dart';

class CustomerDetail {
  final Customer customer;
  final List<Order> orders;
  final List<Sale> sales;
  const CustomerDetail(this.customer, this.orders, this.sales);
}

class CustomerService {
  final ApiClient api;
  CustomerService(this.api);

  Future<PagedResult<Customer>> list({String q = '', int page = 1, int per = 20}) async {
    final r = await api.get('customers.php', query: {'q': q, 'p': page, 'per': per});
    final m = r.map;
    return PagedResult(
        J.listOf(m['items'], Customer.fromJson), Pagination.fromJson(m['pagination']));
  }

  Future<CustomerDetail> detail(int id) async {
    final m = (await api.get('customers.php', query: {'id': id})).map;
    return CustomerDetail(
      Customer.fromJson(J.map(m['customer'])),
      J.listOf(m['orders'], Order.fromJson),
      J.listOf(m['sales'], Sale.fromJson),
    );
  }

  Future<Saved<Customer>> create(CustomerInput input) async {
    final r = await api.post('customers.php', data: input.toJson());
    return Saved(Customer.fromJson(J.map(r.map['customer'])), r.message);
  }

  Future<Saved<Customer>> update(int id, CustomerInput input) async {
    final r = await api.put('customers.php', query: {'id': id}, data: input.toJson());
    return Saved(Customer.fromJson(J.map(r.map['customer'])), r.message);
  }

  Future<String> delete(int id) async =>
      (await api.delete('customers.php', query: {'id': id})).message;
}
