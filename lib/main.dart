import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'database/db_helper.dart';
import 'providers/auth_provider.dart';
import 'providers/category_provider.dart';
import 'providers/customer_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/pos_provider.dart';
import 'providers/product_provider.dart';
import 'providers/reports_provider.dart';
import 'providers/returns_provider.dart';
import 'providers/sales_provider.dart';
import 'providers/supplier_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'theme/app_theme.dart';
import 'utils/db_initializer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Disable google_fonts HTTP fetching — app is 100% offline.
  // Fonts will gracefully fall back to system defaults.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Initialize SQLite FFI Platform Engine
  DBInitializer.initEngine();

  // Initialize SQLite Database instance
  final dbHelper = DBHelper();
  await dbHelper.database;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => InventoryProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => PosProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => CustomerProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => SupplierProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => SalesProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => ReturnsProvider(dbHelper: dbHelper),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportsProvider(dbHelper: dbHelper),
        ),
      ],
      child: const KCStoreApp(),
    ),
  );
}

class KCStoreApp extends StatelessWidget {
  const KCStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KC Store — Fashion Retail POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (auth.isLoggedIn) {
            return const MainNavigationScreen();
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
