import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/meta.dart';
import '../services/meta_service.dart';

class MetaProvider extends ChangeNotifier {
  final MetaService _service;
  MetaProvider(this._service);

  /// Always usable: falls back to built-in defaults until loaded.
  Meta meta = Meta.fallback;
  bool loaded = false;
  bool loading = false;

  Future<void> load({bool force = false}) async {
    if ((loaded && !force) || loading) return;
    loading = true;
    try {
      meta = await _service.fetch();
      loaded = true;
    } on ApiException {
      // Keep defaults; retried on next start or when forced.
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
