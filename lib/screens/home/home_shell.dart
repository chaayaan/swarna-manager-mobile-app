import 'package:flutter/material.dart';

import '../orders/order_list_screen.dart';
import '../profile/more_screen.dart';
import '../sales/sale_form_screen.dart';
import '../stock/stock_list_screen.dart';
import 'dashboard_screen.dart';

/// Bottom navigation: Home · Orders · Sale · Stock · More.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Switches tab from anywhere below the shell.
  static void goTo(BuildContext context, int index) {
    context.findAncestorStateOfType<HomeShellState>()?.goTo(index);
  }

  static const int home = 0;
  static const int orders = 1;
  static const int sale = 2;
  static const int stock = 3;
  static const int more = 4;

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _visited = <int>{0};

  void goTo(int index) {
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const DashboardScreen(),
      const OrderListScreen(),
      const SaleFormScreen(embedded: true),
      const StockListScreen(),
      const MoreScreen(),
    ];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goTo(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < pages.length; i++)
              _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: goTo,
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Orders'),
            NavigationDestination(
                icon: Icon(Icons.point_of_sale_outlined),
                selectedIcon: Icon(Icons.point_of_sale),
                label: 'Sale'),
            NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Stock'),
            NavigationDestination(
                icon: Icon(Icons.menu_rounded), selectedIcon: Icon(Icons.menu_open), label: 'More'),
          ],
        ),
      ),
    );
  }
}
