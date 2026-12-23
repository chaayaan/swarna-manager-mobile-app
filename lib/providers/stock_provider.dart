import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/stock_item.dart';
import '../services/stock_service.dart';
import 'dashboard_provider.dart';
import 'paged_provider.dart';

class StockProvider extends ChangeNotifier with Resettable {
  final StockService _service;
  StockProvider(this._service);

  DashboardProvider? _dashboard;
  void attach(DashboardProvider d) => _dashboard = d;

  List<StockItem> items = [];
  StockTotals totals = const StockTotals();
  String filter = 'all';
  String query = '';
  bool loading = false;
  bool loaded = false;
  ApiException? error;
  int _request = 0;
  Timer? _debounce;

  Future<void> refresh({bool silent = false}) async {
    final req = ++_request;
    if (!silent || items.isEmpty) {
      loading = true;
      notifyListeners();
    }
    try {
      final res = await _service.list(filter: filter, q: query);
      if (req != _request) return;
      items = res.items;
      totals = res.totals;
      error = null;
      loaded = true;
    } on ApiException catch (e) {
      if (req != _request) return;
      error = e;
    } finally {
      if (req == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> ensureLoaded() async {
    if (!loaded && !loading) await refresh();
  }

  void setFilter(String f) {
    if (f == filter) return;
    filter = f;
    refresh();
  }

  void setQuery(String q) {
    final value = q.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (value == query) return;
      query = value;
      refresh();
    });
  }

  Future<List<StockItem>> available({int? forSale}) => _service.available(forSale: forSale);

  Future<StockItem> detail(int id) => _service.detail(id);

  Future<String> create(StockInput input) async {
    final r = await _service.create(input);
    _afterWrite();
    return r.message;
  }

  Future<String> update(int id, StockInput input) async {
    final r = await _service.update(id, input);
    items = [for (final s in items) s.id == id ? r.value : s];
    notifyListeners();
    _afterWrite();
    return r.message;
  }

  Future<String> delete(int id) async {
    final msg = await _service.delete(id);
    items = items.where((s) => s.id != id).toList();
    notifyListeners();
    _afterWrite();
    return msg;
  }

  /// Sales change available quantities.
  void invalidate() {
    if (loaded) refresh(silent: true);
  }

  void _afterWrite() {
    refresh(silent: true);
    _dashboard?.invalidate();
  }

  @override
  void reset() {
    _debounce?.cancel();
    _request++;
    items = [];
    totals = const StockTotals();
    filter = 'all';
    query = '';
    loading = false;
    loaded = false;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
