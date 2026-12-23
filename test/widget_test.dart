import 'package:flutter_test/flutter_test.dart';
import 'package:swarna_manager/core/api_response.dart';
import 'package:swarna_manager/core/calc.dart';
import 'package:swarna_manager/core/formatters.dart';
import 'package:swarna_manager/core/weight.dart';
import 'package:swarna_manager/models/order.dart';
import 'package:swarna_manager/models/weight.dart';

void main() {
  group('WeightMath', () {
    test('1 Vori = 11.664 g and 1 Point = 0.01215 g', () {
      expect(WeightMath.toGram(1, 0, 0, 0), 11.664);
      expect(WeightMath.gramPerPoint, closeTo(0.01215, 1e-9));
    });

    test('parts round-trip through grams', () {
      final g = WeightMath.toGram(2, 3, 4, 5);
      expect(WeightMath.fromGram(g), [2, 3, 4, 5]);
    });

    test('text format', () {
      expect(WeightMath.text(2, 3, 4, 0), '2 Vori 3 Ana 4 Roti (${WeightMath.toGram(2, 3, 4, 0).toStringAsFixed(3)} g)');
      expect(WeightMath.partsText(0, 0, 0, 0), '0 Vori');
    });

    test('gold price = gram / 11.664 × price per vori', () {
      expect(WeightMath.goldPrice(11.664, 120000), 120000);
      expect(WeightMath.goldPrice(5.832, 120000), 60000);
    });
  });

  group('Calc', () {
    test('total never below zero and due = total - paid', () {
      const line = LineCalc(gram: 11.664, pricePerVori: 100000, makingCharge: 5000);
      expect(line.lineTotal, 105000);
      final totals = TotalsCalc.of([line], 2000);
      expect(totals.total, 103000);
      expect(totals.due(3000), 100000);
      expect(TotalsCalc.of([line], 999999).total, 0);
    });
  });

  group('Formatting & parsing', () {
    test('money uses Indian grouping', () {
      expect(Fmt.money(123456), '৳ 1,23,456.00');
      expect(Fmt.money(12345678.5), '৳ 1,23,45,678.50');
    });

    test('numbers may arrive as int, double or string', () {
      expect(J.dbl(5), 5.0);
      expect(J.dbl('5.5'), 5.5);
      expect(J.dbl(null), 0);
      expect(J.boolean(1), true);
    });

    test('weight object parses from server shape', () {
      final w = Weight.fromJson({'gram': 25.432, 'vori': 2, 'ana': 2, 'roti': 0, 'point': 0, 'text': 'x'});
      expect(w.vori, 2);
      expect(w.gram, 25.432);
      expect(w.toJson(), {'vori': 2, 'ana': 2, 'roti': 0, 'point': 0});
    });

    test('order parses with int/double mix', () {
      final o = Order.fromJson({
        'id': 7,
        'customer_name': 'Rahim',
        'total_amount': 1000,
        'paid_amount': 250.5,
        'due': '749.5',
        'status': 'delivered',
        'is_locked': false,
        'status_locked': true,
        'items': [
          {'id': 1, 'ornament_name': 'Ring', 'weight': {'gram': 11.664, 'vori': 1, 'ana': 0, 'roti': 0, 'point': 0}, 'price_per_vori': 100000, 'gold_price': 100000, 'making_charge': 0, 'line_total': 100000}
        ],
      });
      expect(o.due, 749.5);
      expect(o.statusLocked, true);
      expect(o.items.single.weight.vori, 1);
    });
  });
}
