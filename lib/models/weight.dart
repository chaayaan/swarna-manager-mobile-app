import '../core/api_response.dart';
import '../core/weight.dart';

/// Server weight object: `{gram, vori, ana, roti, point, text}`.
class Weight {
  final double gram;
  final int vori;
  final int ana;
  final int roti;
  final int point;
  final String serverText;

  const Weight({
    this.gram = 0,
    this.vori = 0,
    this.ana = 0,
    this.roti = 0,
    this.point = 0,
    this.serverText = '',
  });

  static const Weight zero = Weight();

  factory Weight.fromParts(int vori, int ana, int roti, int point) => Weight(
        vori: vori,
        ana: ana,
        roti: roti,
        point: point,
        gram: WeightMath.toGram(vori, ana, roti, point),
      );

  factory Weight.fromGram(double gram) {
    final p = WeightMath.fromGram(gram);
    return Weight(
        gram: WeightMath.round3(gram), vori: p[0], ana: p[1], roti: p[2], point: p[3]);
  }

  factory Weight.fromJson(dynamic json) {
    if (json is num) return Weight.fromGram(json.toDouble());
    final m = J.map(json);
    if (m.isEmpty) return zero;
    final hasParts = m.containsKey('vori') ||
        m.containsKey('ana') ||
        m.containsKey('roti') ||
        m.containsKey('point');
    final gram = J.dbl(m['gram']);
    if (!hasParts) return Weight.fromGram(gram);
    final v = J.integer(m['vori']);
    final a = J.integer(m['ana']);
    final r = J.integer(m['roti']);
    final p = J.integer(m['point']);
    return Weight(
      gram: m.containsKey('gram') ? gram : WeightMath.toGram(v, a, r, p),
      vori: v,
      ana: a,
      roti: r,
      point: p,
      serverText: J.str(m['text']),
    );
  }

  /// Body format for the API: `{"vori":1,"ana":8,"roti":0,"point":0}`.
  Map<String, dynamic> toJson() =>
      {'vori': vori, 'ana': ana, 'roti': roti, 'point': point};

  /// Flat multipart fields.
  Map<String, dynamic> toFlat() => toJson();

  bool get isZero => vori == 0 && ana == 0 && roti == 0 && point == 0 && gram <= 0;

  Weight times(int qty) => Weight.fromGram(gram * qty);

  /// "2 Vori 3 Ana 4 Roti"
  String get partsText => WeightMath.partsText(vori, ana, roti, point);

  /// "2 Vori 3 Ana 4 Roti (25.432 g)"
  String get text => '$partsText (${gram.toStringAsFixed(3)} g)';

  @override
  String toString() => text;
}
