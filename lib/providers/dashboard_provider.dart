import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/dashboard.dart';
import '../services/dashboard_service.dart';
import 'paged_provider.dart';

class DashboardProvider extends ChangeNotifier with Resettable {
  final DashboardService _service;
  DashboardProvider(this._service);

  Dashboard? data;
  bool loading = false;
  ApiException? error;
  int _request = 0;

  Future<void> load({bool silent = false}) async {
    final req = ++_request;
    if (!silent || data == null) {
      loading = true;
      notifyListeners();
    }
    try {
      final d = await _service.fetch();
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

  /// Called by other providers after a write; only refreshes if loaded.
  void invalidate() {
    if (data != null || error != null) load(silent: true);
  }

  @override
  void reset() {
    _request++;
    data = null;
    loading = false;
    error = null;
    notifyListeners();
  }
}
