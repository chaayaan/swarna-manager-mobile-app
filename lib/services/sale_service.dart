import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/pagination.dart';
import '../models/payment.dart';
import '../models/sale.dart';
import '../models/shop.dart';

class SalePage {
  final List<Sale> items;
  final Pagination pagination;
  final SaleSummary summary;
  const SalePage(this.items, this.pagination, this.summary);
}

class SaleWithShop {
  final Sale sale;
  final Shop? shop;
  const SaleWithShop(this.sale, this.shop);

  factory SaleWithShop.fromMap(Map<String, dynamic> m) =>
      SaleWithShop(Sale.fromJson(J.map(m['sale'])), Shop.maybe(m['shop']));
}

class SaleService {
  final ApiClient api;
  SaleService(this.api);

  Future<SalePage> list({
    String filter = 'all',
    String q = '',
    String? from,
    String? to,
    int page = 1,
    int per = 20,
  }) async {
    final m = (await api.get('sales.php', query: {
      'f': filter,
      'q': q,
      'from': from,
      'to': to,
      'p': page,
      'per': per,
    }))
        .map;
    return SalePage(
      J.listOf(m['items'], Sale.fromJson),
      Pagination.fromJson(m['pagination']),
      SaleSummary.fromJson(m['summary']),
    );
  }

  Future<SaleWithShop> detail(int id) async =>
      SaleWithShop.fromMap((await api.get('sales.php', query: {'id': id})).map);

  Future<Saved<SaleWithShop>> create(SaleInput input) async {
    final r = await api.post('sales.php', data: input.toCreateJson());
    return Saved(SaleWithShop.fromMap(r.map), r.message);
  }

  Future<Saved<SaleWithShop>> update(int id, SaleInput input) async {
    final r = await api.put('sales.php', query: {'id': id}, data: input.toUpdateJson());
    return Saved(SaleWithShop.fromMap(r.map), r.message);
  }

  Future<List<Payment>> payments(int saleId) async {
    final m = (await api.get('sale_payments.php', query: {'sale_id': saleId})).map;
    return J.listOf(m['payments'], Payment.fromJson);
  }

  Future<Saved<SaleWithShop>> addPayment(int saleId, PaymentInput input) async {
    final r = await api.post('sale_payments.php',
        data: {'sale_id': saleId, ...input.toJson()});
    return Saved(SaleWithShop.fromMap(r.map), r.message);
  }
}
