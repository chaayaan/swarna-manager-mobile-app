import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/stock_item.dart';

class StockList {
  final String filter;
  final StockTotals totals;
  final List<StockItem> items;
  const StockList(this.filter, this.totals, this.items);
}

class StockService {
  final ApiClient api;
  StockService(this.api);

  Future<StockList> list({String filter = 'all', String q = ''}) async {
    final m = (await api.get('stock.php', query: {'f': filter, 'q': q})).map;
    return StockList(
      J.str(m['filter'], filter),
      StockTotals.fromJson(m['totals']),
      J.listOf(m['items'], StockItem.fromJson),
    );
  }

  /// Sellable items. While editing a sale pass [forSale] so its own
  /// quantities are added back to `available`.
  Future<List<StockItem>> available({int? forSale}) async {
    final m = (await api.get('stock.php', query: {'available': 1, 'for_sale': forSale})).map;
    return J.listOf(m['items'], StockItem.fromJson);
  }

  Future<StockItem> detail(int id) async =>
      StockItem.fromJson(J.map((await api.get('stock.php', query: {'id': id})).map['item']));

  Future<Saved<StockItem>> create(StockInput input) => _save(null, input);

  Future<Saved<StockItem>> update(int id, StockInput input) => _save(id, input);

  Future<Saved<StockItem>> _save(int? id, StockInput input) async {
    final fields = input.toFields(isEdit: id != null);
    final query = id == null ? null : {'id': id};
    final ApiResponse r;
    if (input.imagePath != null) {
      final form = FormData.fromMap({
        ...fields,
        'image': await MultipartFile.fromFile(input.imagePath!,
            filename: input.imagePath!.split(RegExp(r'[\\/]')).last),
      });
      r = await api.postForm('stock.php', form, query: query);
    } else {
      r = await api.post('stock.php', data: fields, query: query);
    }
    return Saved(StockItem.fromJson(J.map(r.map['item'])), r.message);
  }

  Future<String> delete(int id) async =>
      (await api.delete('stock.php', query: {'id': id})).message;
}
