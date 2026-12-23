import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../core/api_response.dart';
import '../models/user.dart';
import '../services/profile_service.dart';
import 'auth_provider.dart';
import 'paged_provider.dart';

class ProfileProvider extends ChangeNotifier with Resettable {
  final ProfileService _service;
  ProfileProvider(this._service);

  AuthProvider? _auth;
  void attach(AuthProvider a) => _auth = a;

  ProfileData? data;
  bool loading = false;
  bool saving = false;
  bool photoBusy = false;
  ApiException? error;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      data = await _service.fetch();
      error = null;
      _auth?.setUser(data!.user);
    } on ApiException catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<String> update({
    required String name,
    required String phone,
    required String address,
  }) async {
    saving = true;
    notifyListeners();
    try {
      final r = await _service.update(name: name, phone: phone, address: address);
      data = r.value;
      _auth?.setUser(r.value.user);
      return r.message;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<String> uploadPhoto(String path) => _photo(() => _service.uploadPhoto(path));

  Future<String> removePhoto() => _photo(_service.removePhoto);

  Future<String> _photo(Future<Saved<User>> Function() call) async {
    photoBusy = true;
    notifyListeners();
    try {
      final r = await call();
      final user = r.value;
      _auth?.setUser(user);
      if (data != null) {
        data = ProfileData(
            user: user, shop: data!.shop, hasShop: data!.hasShop, documents: data!.documents);
      }
      return r.message;
    } finally {
      photoBusy = false;
      notifyListeners();
    }
  }

  Future<String> changePassword({
    required String current,
    required String newPassword,
    required String confirm,
  }) async {
    saving = true;
    notifyListeners();
    try {
      return await _service.changePassword(
          current: current, newPassword: newPassword, confirm: confirm);
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void reset() {
    data = null;
    error = null;
    notifyListeners();
  }
}
