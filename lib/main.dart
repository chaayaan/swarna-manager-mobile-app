import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/config.dart';
import 'core/storage.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/customer_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/document_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/meta_provider.dart';
import 'providers/order_provider.dart';
import 'providers/paged_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/sale_provider.dart';
import 'providers/shop_provider.dart';
import 'providers/stock_provider.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/orders/order_list_screen.dart';
import 'screens/shop/shop_setup_screen.dart';
import 'services/auth_service.dart';
import 'services/customer_service.dart';
import 'services/dashboard_service.dart';
import 'services/document_service.dart';
import 'services/expense_service.dart';
import 'services/meta_service.dart';
import 'services/order_service.dart';
import 'services/profile_service.dart';
import 'services/sale_service.dart';
import 'services/shop_service.dart';
import 'services/stock_service.dart';

/// Used for navigation triggered outside the widget tree (401 / 409 handlers).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const SwarnaApp());
}

class SwarnaApp extends StatelessWidget {
  const SwarnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = TokenStorage();
    final api = ApiClient(storage);
    return MultiProvider(
      providers: [
        Provider<TokenStorage>.value(value: storage),
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider(
            create: (_) => AuthProvider(AuthService(api), storage, api)..bootstrap()),
        ChangeNotifierProvider(create: (_) => MetaProvider(MetaService(api))..load()),
        ChangeNotifierProvider(create: (_) => DashboardProvider(DashboardService(api))),
        ChangeNotifierProvider(create: (_) => CustomerProvider(CustomerService(api))),
        ChangeNotifierProxyProvider<DashboardProvider, StockProvider>(
          create: (_) => StockProvider(StockService(api)),
          update: (_, dash, stock) => stock!..attach(dash),
        ),
        ChangeNotifierProxyProvider2<DashboardProvider, CustomerProvider, OrderProvider>(
          create: (_) => OrderProvider(OrderService(api)),
          update: (_, dash, cust, orders) => orders!..attach(dash, cust),
        ),
        ChangeNotifierProxyProvider3<DashboardProvider, CustomerProvider, StockProvider,
            SaleProvider>(
          create: (_) => SaleProvider(SaleService(api)),
          update: (_, dash, cust, stock, sales) => sales!..attach(dash, cust, stock),
        ),
        ChangeNotifierProxyProvider<DashboardProvider, ExpenseProvider>(
          create: (_) => ExpenseProvider(ExpenseService(api)),
          update: (_, dash, exp) => exp!..attach(dash),
        ),
        ChangeNotifierProvider(create: (_) => DocumentProvider(DocumentService(api))),
        ChangeNotifierProxyProvider<AuthProvider, ShopProvider>(
          create: (_) => ShopProvider(ShopService(api)),
          update: (_, auth, shop) => shop!..attach(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (_) => ProfileProvider(ProfileService(api)),
          update: (_, auth, profile) => profile!..attach(auth),
        ),
      ],
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  late final AuthProvider _auth;
  AuthStatus _last = AuthStatus.unknown;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  /// When the auth state changes (login, logout, 401, SHOP_REQUIRED) close
  /// every pushed screen so AuthGate shows the right root screen.
  void _onAuthChanged() {
    final status = _auth.status;
    if (status == _last) return;
    final previous = _last;
    _last = status;
    if (previous != AuthStatus.unknown || status != AuthStatus.authenticated) {
      navigatorKey.currentState?.popUntil((r) => r.isFirst);
    }
    if (status == AuthStatus.unauthenticated) _resetUserData();
  }

  void _resetUserData() {
    final resettables = <Resettable>[
      context.read<DashboardProvider>(),
      context.read<CustomerProvider>(),
      context.read<StockProvider>(),
      context.read<OrderProvider>(),
      context.read<SaleProvider>(),
      context.read<ExpenseProvider>(),
      context.read<DocumentProvider>(),
      context.read<ProfileProvider>(),
    ];
    for (final r in resettables) {
      r.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.light(),
      home: const AuthGate(),
      // OtpVerifyScreen and ResetPasswordScreen take constructor arguments
      // and are opened with MaterialPageRoute.
      onGenerateRoute: (settings) => switch (settings.name) {
        ForgotPasswordScreen.routeName => MaterialPageRoute(
            settings: settings,
            builder: (_) => ForgotPasswordScreen(email: settings.arguments as String?),
          ),
        _ => null,
      },
    );
  }
}

/// Chooses the root screen from [AuthProvider.status].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>((a) => a.status);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (status) {
        AuthStatus.unknown => const SplashScreen(key: ValueKey('splash')),
        AuthStatus.unauthenticated => const LoginScreen(key: ValueKey('login')),
        AuthStatus.needsShop =>
          const ShopSetupScreen(key: ValueKey('shop'), onboarding: true),
        AuthStatus.authenticated => const OrderListScreen(key: ValueKey('home')),
      },
    );
  }
}
