import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/providers/dashboard_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Dashboard Metrics & SQLite Aggregation Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_dash_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_dash.db';
      dbHelper = DBHelper();
      await dbHelper.initDatabase(customPath: testDbPath);
    });

    tearDown(() async {
      await dbHelper.close();
      final file = File(testDbPath);
      if (await file.exists()) {
        await file.delete();
      }
    });

    test('1. Calculates today revenue and transaction count from SQLite', () async {
      final nowStr = DateTime.now().toIso8601String();

      // Insert 2 sales today
      await dbHelper.insert('sales', {
        'id': 'sale_001',
        'invoiceNumber': 'INV-20260826-001',
        'customerId': null,
        'totalAmount': 4500.0,
        'taxAmount': 0.0,
        'discountAmount': 0.0,
        'paymentMethod': 'Cash',
        'amountTendered': 5000.0,
        'changeGiven': 500.0,
        'timestamp': nowStr,
      });

      await dbHelper.insert('sales', {
        'id': 'sale_002',
        'invoiceNumber': 'INV-20260826-002',
        'customerId': null,
        'totalAmount': 2500.0,
        'taxAmount': 0.0,
        'discountAmount': 0.0,
        'paymentMethod': 'Card',
        'amountTendered': 2500.0,
        'changeGiven': 0.0,
        'timestamp': nowStr,
      });

      final revenue = await dbHelper.getTodayRevenue();
      final count = await dbHelper.getTodayTransactionCount();

      expect(revenue, equals(7000.0));
      expect(count, equals(2));
    });

    test('2. Counts total products and low stock products accurately', () async {
      final nowStr = DateTime.now().toIso8601String();

      // Insert 3 products: 2 normal stock, 1 low stock
      await dbHelper.insert('products', {
        'id': 'prod_001',
        'name': 'Silk Dress',
        'category': 'Dresses',
        'price': 8500.0,
        'cost': 5000.0,
        'stockQuantity': 15,
        'createdAt': nowStr,
        'updatedAt': nowStr,
      });

      await dbHelper.insert('products', {
        'id': 'prod_002',
        'name': 'Cotton Top',
        'category': 'Tops',
        'price': 2500.0,
        'cost': 1200.0,
        'stockQuantity': 3, // Low stock (<= 5)
        'createdAt': nowStr,
        'updatedAt': nowStr,
      });

      await dbHelper.insert('products', {
        'id': 'prod_003',
        'name': 'Denim Jacket',
        'category': 'Outerwear',
        'price': 6500.0,
        'cost': 4000.0,
        'stockQuantity': 20,
        'createdAt': nowStr,
        'updatedAt': nowStr,
      });

      final totalProducts = await dbHelper.getTotalProductsCount();
      final lowStock = await dbHelper.getLowStockCount(threshold: 5);

      expect(totalProducts, equals(3));
      expect(lowStock, equals(1));
    });

    test('3. DashboardProvider loads and exposes SQLite metrics', () async {
      final nowStr = DateTime.now().toIso8601String();

      await dbHelper.insert('sales', {
        'id': 'sale_100',
        'invoiceNumber': 'INV-20260826-100',
        'customerId': null,
        'totalAmount': 3200.0,
        'taxAmount': 0.0,
        'discountAmount': 0.0,
        'paymentMethod': 'Digital',
        'amountTendered': 3200.0,
        'changeGiven': 0.0,
        'timestamp': nowStr,
      });

      final provider = DashboardProvider(dbHelper: dbHelper);
      await provider.loadDashboardMetrics();

      expect(provider.isLoading, isFalse);
      expect(provider.todayRevenue, equals(3200.0));
      expect(provider.todayTransactions, equals(1));
      expect(provider.recentSales.length, equals(1));
      expect(provider.recentSales.first['invoiceNumber'], equals('INV-20260826-100'));
    });
  });
}
