import '../core/api_response.dart';
import 'otp.dart';

/// A selectable value that may come from the server as a plain string or as
/// an object like `{value/key, label/name, amount}`.
class Option {
  final String value;
  final String label;
  final double? amount;

  const Option(this.value, this.label, {this.amount});

  factory Option.fromJson(dynamic json) {
    if (json is Map) {
      final m = Map<String, dynamic>.from(json);
      final value = J.str(m['value'] ?? m['key'] ?? m['id'] ?? m['code'] ??
          m['f'] ?? m['name'] ?? m['label'] ?? m['title'] ?? m['details']);
      final label = J.str(m['label'] ?? m['name'] ?? m['title'] ??
          m['text'] ?? m['details'] ?? m['expense_details'] ?? value);
      return Option(value, label, amount: J.dblOrNull(m['amount']));
    }
    final s = J.str(json);
    return Option(s, _prettify(s));
  }

  static String _prettify(String s) {
    if (s.isEmpty) return s;
    final t = s.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }

  static List<Option> listFrom(dynamic v) =>
      J.list(v).map((e) => Option.fromJson(e)).where((o) => o.value.isNotEmpty).toList();
}

class UploadLimits {
  final List<String> imageTypes;
  final int profilePhotoMax;
  final int shopLogoMax;
  final int stockImageMax;
  final List<String> documentTypes;
  final int documentMax;
  final int documentTrashDays;

  const UploadLimits({
    this.imageTypes = const ['jpg', 'jpeg', 'png', 'webp'],
    this.profilePhotoMax = 3 * 1024 * 1024,
    this.shopLogoMax = 2 * 1024 * 1024,
    this.stockImageMax = 3 * 1024 * 1024,
    this.documentTypes = const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'doc', 'docx'],
    this.documentMax = 10 * 1024 * 1024,
    this.documentTrashDays = 30,
  });

  /// Size limits may be sent in bytes or in MB; normalise to bytes.
  static int _bytes(dynamic v, int fallback) {
    final n = J.dbl(v, -1);
    if (n <= 0) return fallback;
    if (n < 1024) return (n * 1024 * 1024).round();
    return n.round();
  }

  static List<String> _types(dynamic v, List<String> fallback) {
    final list = J.strings(v)
        .map((e) => e.toLowerCase().replaceAll('.', '').trim())
        .map((e) => e.contains('/') ? e.split('/').last : e)
        .where((e) => e.isNotEmpty)
        .toList();
    if (list.isEmpty) return fallback;
    if (list.contains('jpg') && !list.contains('jpeg')) list.add('jpeg');
    if (list.contains('jpeg') && !list.contains('jpg')) list.add('jpg');
    return list;
  }

  factory UploadLimits.fromJson(dynamic json) {
    const d = UploadLimits();
    final m = J.map(json);
    return UploadLimits(
      imageTypes: _types(m['image_types'], d.imageTypes),
      profilePhotoMax: _bytes(m['profile_photo_max'], d.profilePhotoMax),
      shopLogoMax: _bytes(m['shop_logo_max'], d.shopLogoMax),
      stockImageMax: _bytes(m['stock_image_max'], d.stockImageMax),
      documentTypes: _types(m['document_types'], d.documentTypes),
      documentMax: _bytes(m['document_max'], d.documentMax),
      documentTrashDays: J.integer(m['document_trash_days'], d.documentTrashDays),
    );
  }

  static String sizeText(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return '${mb == mb.roundToDouble() ? mb.toInt() : mb.toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).round()} KB';
  }
}

class Meta {
  final String appName;
  final String currency;
  final List<String> karats;
  final List<Option> payMethods;
  final List<Option> orderStatuses;
  final List<Option> saleStatuses;
  final List<Option> orderFilters;
  final List<Option> saleFilters;
  final List<Option> stockFilters;
  final List<Option> documentFilters;
  final List<Option> expenseQuick;
  final int maxVori;
  final int maxAna;
  final int maxRoti;
  final int maxPoint;
  final UploadLimits uploads;
  final int tokenTtlDays;
  final OtpRules otp;

  const Meta({
    this.appName = 'Swarna Manager',
    this.currency = '৳',
    this.karats = const ['22K', '21K', '18K', 'Traditional'],
    this.payMethods = const [
      Option('cash', 'Cash'),
      Option('bkash', 'bKash'),
      Option('nagad', 'Nagad'),
      Option('bank', 'Bank'),
      Option('card', 'Card'),
    ],
    this.orderStatuses = const [
      Option('pending', 'Pending'),
      Option('processing', 'Processing'),
      Option('ready', 'Ready'),
      Option('delivered', 'Delivered'),
      Option('cancelled', 'Cancelled'),
    ],
    this.saleStatuses = const [
      Option('due', 'Due'),
      Option('partial', 'Partial'),
      Option('paid', 'Paid'),
    ],
    this.orderFilters = const [
      Option('all', 'All'),
      Option('due', 'Due'),
      Option('pending', 'Pending'),
      Option('processing', 'Processing'),
      Option('ready', 'Ready'),
      Option('delivered', 'Delivered'),
      Option('cancelled', 'Cancelled'),
    ],
    this.saleFilters = const [
      Option('all', 'All'),
      Option('today', 'Today'),
      Option('due', 'Due'),
      Option('partial', 'Partial'),
      Option('paid', 'Paid'),
    ],
    this.stockFilters = const [
      Option('all', 'All'),
      Option('in', 'In stock'),
      Option('out', 'Out of stock'),
    ],
    this.documentFilters = const [
      Option('active', 'Active'),
      Option('trash', 'Trash'),
    ],
    this.expenseQuick = const [],
    this.maxVori = 999,
    this.maxAna = 15,
    this.maxRoti = 5,
    this.maxPoint = 9,
    this.uploads = const UploadLimits(),
    this.tokenTtlDays = 30,
    this.otp = const OtpRules(),
  });

  static const Meta fallback = Meta();

  factory Meta.fromJson(Map<String, dynamic> m) {
    const d = Meta.fallback;
    List<Option> opts(dynamic v, List<Option> def) {
      final l = Option.listFrom(v);
      return l.isEmpty ? def : l;
    }

    final filters = J.map(m['filters']);
    final weight = J.map(m['weight']);
    final max = J.map(weight['max']);
    final karats = J.list(m['karats'])
        .map((e) => e is Map ? Option.fromJson(e).value : J.str(e))
        .where((e) => e.isNotEmpty)
        .toList();
    return Meta(
      appName: J.str(m['app_name'], d.appName),
      currency: J.str(m['currency'], d.currency),
      karats: karats.isEmpty ? d.karats : karats,
      payMethods: opts(m['pay_methods'], d.payMethods),
      orderStatuses: opts(m['order_statuses'], d.orderStatuses),
      saleStatuses: opts(m['sale_statuses'], d.saleStatuses),
      orderFilters: opts(filters['orders'], d.orderFilters),
      saleFilters: opts(filters['sales'], d.saleFilters),
      stockFilters: opts(filters['stock'], d.stockFilters),
      documentFilters: opts(filters['documents'], d.documentFilters),
      expenseQuick: Option.listFrom(m['expense_quick']),
      maxVori: J.integer(max['vori'], d.maxVori),
      maxAna: J.integer(max['ana'], d.maxAna),
      maxRoti: J.integer(max['roti'], d.maxRoti),
      maxPoint: J.integer(max['point'], d.maxPoint),
      uploads: UploadLimits.fromJson(m['uploads']),
      tokenTtlDays: J.integer(m['token_ttl_days'], d.tokenTtlDays),
      otp: OtpRules.fromJson(J.mapOrNull(m['otp'])),
    );
  }

  String payMethodLabel(String? value) {
    if (value == null || value.isEmpty) return '—';
    for (final o in payMethods) {
      if (o.value == value) return o.label;
    }
    return value[0].toUpperCase() + value.substring(1);
  }

  String orderStatusLabel(String value) {
    for (final o in orderStatuses) {
      if (o.value == value) return o.label;
    }
    return value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
  }
}
