import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/shop.dart';

class ShopInput {
  final String shopName;
  final String shopTagline;
  final String shopAddress;
  final String contactEmail;
  final String contactPhone;
  final String contactWhatsapp;
  final String shopWebsite;
  final String invoiceTerms;
  final String? logoPath;
  final bool removeLogo;

  const ShopInput({
    required this.shopName,
    this.shopTagline = '',
    this.shopAddress = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.contactWhatsapp = '',
    this.shopWebsite = '',
    this.invoiceTerms = '',
    this.logoPath,
    this.removeLogo = false,
  });

  Map<String, dynamic> toJson() => {
        'shop_name': shopName,
        'shop_tagline': shopTagline,
        'shop_address': shopAddress,
        'contact_email': contactEmail,
        'contact_phone': contactPhone,
        'contact_whatsapp': contactWhatsapp,
        'shop_website': shopWebsite,
        'invoice_terms': invoiceTerms,
        if (removeLogo) 'remove_logo': 1,
      };
}

class ShopService {
  final ApiClient api;
  ShopService(this.api);

  Future<Shop?> fetch() async => Shop.maybe((await api.get('shop.php')).map['shop']);

  /// Creates the shop if none exists, else updates it.
  Future<Saved<Shop>> save(ShopInput input) async {
    final ApiResponse r;
    if (input.logoPath != null) {
      final form = FormData.fromMap({
        ...input.toJson(),
        'shop_logo': await MultipartFile.fromFile(input.logoPath!,
            filename: input.logoPath!.split(RegExp(r'[\\/]')).last),
      });
      r = await api.postForm('shop.php', form);
    } else {
      r = await api.post('shop.php', data: input.toJson());
    }
    return Saved(Shop.fromJson(J.map(r.map['shop'])), r.message);
  }
}
