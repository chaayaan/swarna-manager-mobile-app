import '../core/api_response.dart';

class Shop {
  final int id;
  final String shopName;
  final String? shopLogoUrl;
  final String? shopTagline;
  final String? shopAddress;
  final String? contactEmail;
  final String? contactPhone;
  final String? contactWhatsapp;
  final String? shopWebsite;
  final String? invoiceTerms;
  final List<String> invoiceTermsList;
  final String? createdAt;
  final String? updatedAt;

  const Shop({
    required this.id,
    required this.shopName,
    this.shopLogoUrl,
    this.shopTagline,
    this.shopAddress,
    this.contactEmail,
    this.contactPhone,
    this.contactWhatsapp,
    this.shopWebsite,
    this.invoiceTerms,
    this.invoiceTermsList = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Shop.fromJson(Map<String, dynamic> m) {
    final terms = J.strOrNull(m['invoice_terms']);
    var list = J.strings(m['invoice_terms_list']).where((e) => e.trim().isNotEmpty).toList();
    if (list.isEmpty && terms != null) {
      list = terms.split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return Shop(
      id: J.integer(m['id']),
      shopName: J.str(m['shop_name']),
      shopLogoUrl: J.strOrNull(m['shop_logo_url']),
      shopTagline: J.strOrNull(m['shop_tagline']),
      shopAddress: J.strOrNull(m['shop_address']),
      contactEmail: J.strOrNull(m['contact_email']),
      contactPhone: J.strOrNull(m['contact_phone']),
      contactWhatsapp: J.strOrNull(m['contact_whatsapp']),
      shopWebsite: J.strOrNull(m['shop_website']),
      invoiceTerms: terms,
      invoiceTermsList: list,
      createdAt: J.strOrNull(m['created_at']),
      updatedAt: J.strOrNull(m['updated_at']),
    );
  }

  static Shop? maybe(dynamic v) {
    final m = J.mapOrNull(v);
    return m == null ? null : Shop.fromJson(m);
  }
}
