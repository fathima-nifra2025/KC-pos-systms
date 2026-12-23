import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('SQLite Database & Helper Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store.db';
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

    test('All required database tables are created successfully', () async {
      final db = await dbHelper.database;
      final tablesResult = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
      );
      final tableNames = tablesResult.map((row) => row['name'] as String).toSet();

      final expectedTables = {
        'users',
        'categories',
        'products',
        'customers',
        'suppliers',
        'sales',
        'sale_items',
        'stock_movements',
        'expenses',
        'returns',
        'return_items',
        'settings',
      };

      for (final table in expectedTables) {
        expect(tableNames.contains(table), isTrue, reason: 'Table $table should exist');
      }
    });

    test('Default settings are seeded on creation', () async {
      final settings = await dbHelper.query('settings');
      expect(settings, isNotEmpty);

      final settingsMap = {for (var item in settings) item['key']: item['value']};
      expect(settingsMap['storeName'], equals('KC Store'));
      expect(settingsMap['currency'], equals('LKR'));
      expect(settingsMap['invoicePrefix'], equals('INV'));
    });

    test('Product CRUD operations work correctly', () async {
      final productData = {
        'id': 'prod_001',
        'name': 'Casual Cotton Shirt',
        'category': 'Apparel',
        'price': 2500.00,
        'cost': 1500.00,
        'stockQuantity': 50,
        'barcode': '1234567890123',
        'iconName': 'checkroom',
        'supplierId': 'sup_001',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      // Insert
      await dbHelper.insert('products', productData);

      // Query
      final products = await dbHelper.query('products', where: 'id = ?', whereArgs: ['prod_001']);
      expect(products.length, equals(1));
      expect(products.first['name'], equals('Casual Cotton Shirt'));
      expect(products.first['stockQuantity'], equals(50));

      // Update
      await dbHelper.update(
        'products',
        {'stockQuantity': 45},
        where: 'id = ?',
        whereArgs: ['prod_001'],
      );

      final updated = await dbHelper.query('products', where: 'id = ?', whereArgs: ['prod_001']);
      expect(updated.first['stockQuantity'], equals(45));

      // Delete
      await dbHelper.delete('products', where: 'id = ?', whereArgs: ['prod_001']);
      final remaining = await dbHelper.query('products', where: 'id = ?', whereArgs: ['prod_001']);
      expect(remaining.isEmpty, isTrue);
    });

    test('Atomic sale transaction and ON DELETE CASCADE on sale_items', () async {
      final now = DateTime.now().toIso8601String();

      // Insert initial product
      await dbHelper.insert('products', {
        'id': 'prod_100',
        'name': 'Denim Jeans',
        'category': 'Apparel',
        'price': 4500.0,
        'cost': 2800.0,
        'stockQuantity': 10,
        'createdAt': now,
        'updatedAt': now,
      });

      // Execute Sale Transaction
      await dbHelper.transaction((txn) async {
        await txn.insert('sales', {
          'id': 'sale_001',
          'invoiceNumber': 'INV-20260826-001',
          'customerId': null,
          'totalAmount': 9000.0,
          'taxAmount': 0.0,
          'discountAmount': 0.0,
          'paymentMethod': 'Cash',
          'amountTendered': 10000.0,
          'changeGiven': 1000.0,
          'timestamp': now,
        });

        await txn.insert('sale_items', {
          'id': 'sitem_001',
          'saleId': 'sale_001',
          'productId': 'prod_100',
          'productName': 'Denim Jeans',
          'unitPrice': 4500.0,
          'costPrice': 2800.0,
          'quantity': 2,
          'subtotal': 9000.0,
        });

        await txn.rawUpdate(
          'UPDATE products SET stockQuantity = stockQuantity - ? WHERE id = ?',
          [2, 'prod_100'],
        );
      });

      // Verify stock deducted
      final updatedProd = await dbHelper.query('products', where: 'id = ?', whereArgs: ['prod_100']);
      expect(updatedProd.first['stockQuantity'], equals(8));

      // Verify sale items inserted
      final saleItems = await dbHelper.query('sale_items', where: 'saleId = ?', whereArgs: ['sale_001']);
      expect(saleItems.length, equals(1));

      // Delete sale and verify CASCADE deletion of sale_items
      await dbHelper.delete('sales', where: 'id = ?', whereArgs: ['sale_001']);
      final remainingItems = await dbHelper.query('sale_items', where: 'saleId = ?', whereArgs: ['sale_001']);
      expect(remainingItems.isEmpty, isTrue);
    });

    test('DB migration adds all new columns to v2 schema', () async {
      final db = await dbHelper.database;
      final prodColsResult = await db.rawQuery("PRAGMA table_info(products);");
      final prodCols = prodColsResult.map((r) => r['name'] as String).toSet();

      expect(prodCols.contains('sku'), isTrue);
      expect(prodCols.contains('gender'), isTrue);
      expect(prodCols.contains('material'), isTrue);
      expect(prodCols.contains('discount'), isTrue);
      expect(prodCols.contains('lowStockThreshold'), isTrue);
      expect(prodCols.contains('isActive'), isTrue);
      expect(prodCols.contains('description'), isTrue);
      expect(prodCols.contains('imagePath'), isTrue);
    });
  });
}
