import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/shop.dart';
import '../models/user.dart';

class ProfileData {
  final User user;
  final Shop? shop;
  final bool hasShop;
  final int documents;

  const ProfileData({
    required this.user,
    this.shop,
    this.hasShop = false,
    this.documents = 0,
  });

  factory ProfileData.fromJson(Map<String, dynamic> m) {
    final shop = Shop.maybe(m['shop']);
    return ProfileData(
      user: User.fromJson(J.map(m['user'])),
      shop: shop,
      hasShop: m.containsKey('has_shop') ? J.boolean(m['has_shop']) : shop != null,
      documents: J.integer(m['documents']),
    );
  }
}

class ProfileService {
  final ApiClient api;
  ProfileService(this.api);

  Future<ProfileData> fetch() async =>
      ProfileData.fromJson((await api.get('profile.php')).map);

  Future<Saved<ProfileData>> update({
    required String name,
    required String phone,
    required String address,
  }) async {
    final r = await api.put('profile.php',
        data: {'name': name, 'phone': phone, 'address': address});
    return Saved(ProfileData.fromJson(r.map), r.message);
  }

  Future<Saved<User>> uploadPhoto(String path) async {
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(path,
          filename: path.split(RegExp(r'[\\/]')).last),
    });
    final r = await api.postForm('profile_photo.php', form);
    return Saved(User.fromJson(J.map(r.map['user'])), r.message);
  }

  Future<Saved<User>> removePhoto() async {
    final r = await api.delete('profile_photo.php');
    return Saved(User.fromJson(J.map(r.map['user'])), r.message);
  }

  Future<String> changePassword({
    required String current,
    required String newPassword,
    required String confirm,
  }) async {
    final r = await api.post('profile_password.php',
        data: {'current': current, 'new': newPassword, 'confirm': confirm});
    return r.message;
  }
}
