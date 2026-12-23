import 'package:flutter/foundation.dart';

import '../services/shop_service.dart';
import 'auth_provider.dart';

class ShopProvider extends ChangeNotifier {
  final ShopService _service;
  ShopProvider(this._service);

  AuthProvider? _auth;
  void attach(AuthProvider a) => _auth = a;

  bool saving = false;

  /// Creates or updates the shop, then updates AuthProvider (which routes
  /// from Shop Setup to Home on first creation).
  Future<String> save(ShopInput input) async {
    saving = true;
    notifyListeners();
    try {
      final r = await _service.save(input);
      _auth?.setShop(r.value);
      return r.message;
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
