import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../core/formatters.dart';
import '../models/expense.dart';
import '../services/expense_service.dart';
import 'dashboard_provider.dart';
import 'paged_provider.dart';

class ExpenseProvider extends ChangeNotifier with Resettable {
  final ExpenseService _service;
  ExpenseProvider(this._service);

  DashboardProvider? _dashboard;
  void attach(DashboardProvider d) => _dashboard = d;

  /// First day of the month being viewed.
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  String query = '';
  ExpenseMonth? data;
  bool loading = false;
  ApiException? error;
  int _request = 0;
  Timer? _debounce;

  String get monthKey => Fmt.apiMonth(month);

  bool get isCurrentMonth {
    final now = DateTime.now();
    return month.year == now.year && month.month == now.month;
  }

  Future<void> load({bool silent = false}) async {
    final req = ++_request;
    if (!silent || data == null) {
      loading = true;
      notifyListeners();
    }
    try {
      final d = await _service.month(monthKey, q: query);
      if (req != _request) return;
      data = d;
      error = null;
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

  void previousMonth() => _goTo(DateTime(month.year, month.month - 1));

  void nextMonth() => _goTo(DateTime(month.year, month.month + 1));

  void _goTo(DateTime m) {
    month = m;
    data = null;
    load();
  }

  void setQuery(String q) {
    final value = q.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (value == query) return;
      query = value;
      load();
    });
  }

  Future<String> create(ExpenseInput input) async {
    final r = await _service.create(input);
    _afterWrite();
    return r.message;
  }

  Future<String> update(int id, ExpenseInput input) async {
    final r = await _service.update(id, input);
    _afterWrite();
    return r.message;
  }

  Future<String> delete(int id) async {
    final msg = await _service.delete(id);
    _afterWrite();
    return msg;
  }

  void _afterWrite() {
    load(silent: true);
    _dashboard?.invalidate();
  }

  @override
  void reset() {
    _debounce?.cancel();
    _request++;
    month = DateTime(DateTime.now().year, DateTime.now().month);
    query = '';
    data = null;
    loading = false;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
