import '../core/api_response.dart';
import 'order.dart';
import 'sale.dart';
import 'shop.dart';
import 'user.dart';

class DashboardStats {
  final double todaySales;
  final double monthSales;
  final int monthOrders;
  final double monthExpense;
  final double monthCollection;
  final double orderDue;
  final double saleDue;
  final double totalDue;
  final int activeOrders;
  final int stockPieces;

  const DashboardStats({
    this.todaySales = 0,
    this.monthSales = 0,
    this.monthOrders = 0,
    this.monthExpense = 0,
    this.monthCollection = 0,
    this.orderDue = 0,
    this.saleDue = 0,
    this.totalDue = 0,
    this.activeOrders = 0,
    this.stockPieces = 0,
  });

  factory DashboardStats.fromJson(dynamic json) {
    final m = J.map(json);
    return DashboardStats(
      todaySales: J.dbl(m['today_sales']),
      monthSales: J.dbl(m['month_sales']),
      monthOrders: J.integer(m['month_orders']),
      monthExpense: J.dbl(m['month_expense']),
      monthCollection: J.dbl(m['month_collection']),
      orderDue: J.dbl(m['order_due']),
      saleDue: J.dbl(m['sale_due']),
      totalDue: J.dbl(m['total_due']),
      activeOrders: J.integer(m['active_orders']),
      stockPieces: J.integer(m['stock_pieces']),
    );
  }
}

class Dashboard {
  final String greeting;
  final User? user;
  final Shop? shop;
  final DashboardStats stats;
  final List<Order> recentOrders;
  final List<Sale> recentSales;

  const Dashboard({
    this.greeting = '',
    this.user,
    this.shop,
    this.stats = const DashboardStats(),
    this.recentOrders = const [],
    this.recentSales = const [],
  });

  factory Dashboard.fromJson(Map<String, dynamic> m) {
    final u = J.mapOrNull(m['user']);
    return Dashboard(
      greeting: J.str(m['greeting']),
      user: u == null ? null : User.fromJson(u),
      shop: Shop.maybe(m['shop']),
      stats: DashboardStats.fromJson(m['stats']),
      recentOrders: J.listOf(m['recent_orders'], Order.fromJson),
      recentSales: J.listOf(m['recent_sales'], Sale.fromJson),
    );
  }
}
