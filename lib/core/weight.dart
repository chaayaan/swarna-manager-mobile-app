/// Traditional Bangladeshi gold weight maths (mirror of the server).
///
/// 1 Vori = 16 Ana, 1 Ana = 6 Roti, 1 Roti = 10 Point, 1 Vori = 11.664 g.
class WeightMath {
  WeightMath._();

  static const double gramPerVori = 11.664;
  static const int anaPerVori = 16;
  static const int rotiPerAna = 6;
  static const int pointPerRoti = 10;
  static const int pointPerAna = rotiPerAna * pointPerRoti; // 60
  static const int pointPerVori = anaPerVori * pointPerAna; // 960
  static const double gramPerPoint = gramPerVori / pointPerVori; // 0.01215

  static const int maxVori = 999;
  static const int maxAna = 15;
  static const int maxRoti = 5;
  static const int maxPoint = 9;

  static int toPoints(int vori, int ana, int roti, int point) =>
      vori * pointPerVori + ana * pointPerAna + roti * pointPerRoti + point;

  static double toGram(int vori, int ana, int roti, int point) =>
      round3(toPoints(vori, ana, roti, point) * gramPerPoint);

  /// Splits grams into [vori, ana, roti, point].
  static List<int> fromGram(double gram) {
    var pts = (gram / gramPerPoint).round();
    if (pts < 0) pts = 0;
    final vori = pts ~/ pointPerVori;
    pts %= pointPerVori;
    final ana = pts ~/ pointPerAna;
    pts %= pointPerAna;
    final roti = pts ~/ pointPerRoti;
    final point = pts % pointPerRoti;
    return [vori, ana, roti, point];
  }

  static double round3(double v) => (v * 1000).roundToDouble() / 1000;
  static double round2(double v) => (v * 100).roundToDouble() / 100;

  /// "2 Vori 3 Ana 4 Roti" (zero parts omitted, "0 Vori" when empty).
  static String partsText(int vori, int ana, int roti, int point) {
    final parts = <String>[];
    if (vori > 0) parts.add('$vori Vori');
    if (ana > 0) parts.add('$ana Ana');
    if (roti > 0) parts.add('$roti Roti');
    if (point > 0) parts.add('$point Point');
    return parts.isEmpty ? '0 Vori' : parts.join(' ');
  }

  /// "2 Vori 3 Ana 4 Roti (25.432 g)".
  static String text(int vori, int ana, int roti, int point) =>
      '${partsText(vori, ana, roti, point)} (${toGram(vori, ana, roti, point).toStringAsFixed(3)} g)';

  static String textFromGram(double gram) {
    final p = fromGram(gram);
    return '${partsText(p[0], p[1], p[2], p[3])} (${gram.toStringAsFixed(3)} g)';
  }

  /// Preview of the gold price: gram / 11.664 × price per vori, 2 decimals.
  static double goldPrice(double gram, double pricePerVori) =>
      round2(gram / gramPerVori * pricePerVori);
}
