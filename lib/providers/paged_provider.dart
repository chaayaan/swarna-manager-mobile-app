import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/pagination.dart';

/// Something that holds per-user data and must be cleared on logout.
mixin Resettable {
  void reset();
}

/// Shared state for lists the API paginates (infinite scroll + search).
abstract class PagedProvider<T> extends ChangeNotifier with Resettable {
  static const int pageSize = 20;

  List<T> items = [];
  Pagination pagination = const Pagination();
  bool loading = false;
  bool loadingMore = false;
  bool loaded = false;
  ApiException? error;
  String query = '';

  Timer? _debounce;
  int _request = 0;

  bool get hasMore => pagination.hasMore;

  /// Fetches one page; subclasses also update their own extra state
  /// (summary, filter echo) when [page] == 1.
  @protected
  Future<PagedResult<T>> fetchPage(int page);

  /// Loads page 1 (pull-to-refresh, filter change, after a write).
  Future<void> refresh({bool silent = false}) async {
    final req = ++_request;
    if (!silent || items.isEmpty) {
      loading = true;
      notifyListeners();
    }
    try {
      final res = await fetchPage(1);
      if (req != _request) return;
      items = res.items;
      pagination = res.pagination;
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

  /// Loads the first page only once.
  Future<void> ensureLoaded() async {
    if (!loaded && !loading) await refresh();
  }

  /// Infinite scroll: loads the next page if the server has more.
  Future<void> loadMore() async {
    if (loading || loadingMore || !pagination.hasMore) return;
    final req = _request;
    loadingMore = true;
    notifyListeners();
    try {
      final res = await fetchPage(pagination.page + 1);
      if (req != _request) return;
      items = [...items, ...res.items];
      pagination = res.pagination;
    } on ApiException catch (e) {
      if (req == _request) error = e;
    } finally {
      loadingMore = false;
      notifyListeners();
    }
  }

  /// Search box input, debounced by 400 ms.
  void setQuery(String q) {
    final value = q.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (value == query) return;
      query = value;
      refresh();
    });
  }

  @override
  void reset() {
    _debounce?.cancel();
    _request++;
    items = [];
    pagination = const Pagination();
    loading = false;
    loadingMore = false;
    loaded = false;
    error = null;
    query = '';
    resetExtra();
    notifyListeners();
  }

  /// Subclasses clear their extra state here.
  @protected
  void resetExtra() {}

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
