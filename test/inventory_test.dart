import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/product.dart';
import 'package:kc_store/providers/inventory_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Inventory & Stock Management Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_inv_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_inv.db';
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

    test('1. Stock adjustment (add stock) increases quantity and logs RESTOCK movement', () async {
      final nowStr = DateTime.now().toIso8601String();
      final product = Product(
        id: 'prod_inv_01',
        name: 'Denim Jacket',
        category: 'Outerwear',
        price: 8500.0,
        cost: 5000.0,
        stockQuantity: 10,
        createdAt: nowStr,
        updatedAt: nowStr,
      );
      await dbHelper.insert('products', product.toMap());

      final provider = InventoryProvider(dbHelper: dbHelper);
      await provider.loadInventory();

      final success = await provider.adjustStock(
        productId: 'prod_inv_01',
        adjustmentType: 'add',
        amount: 5,
        reason: 'Restock shipment',
      );

      expect(success, isTrue);
      expect(provider.products.firstWhere((p) => p.id == 'prod_inv_01').stockQuantity, equals(15));

      final movements = await provider.fetchStockMovements('prod_inv_01');
      expect(movements.length, equals(1));
      expect(movements.first.movementType, equals('RESTOCK'));
      expect(movements.first.quantity, equals(5));
      expect(movements.first.note, equals('Restock shipment'));
    });

    test('2. Stock adjustment (remove stock) decreases quantity and logs ADJUSTMENT movement', () async {
      final nowStr = DateTime.now().toIso8601String();
      final product = Product(
        id: 'prod_inv_02',
        name: 'Floral Dress',
        category: 'Dresses',
        price: 4500.0,
        cost: 2500.0,
        stockQuantity: 8,
        createdAt: nowStr,
        updatedAt: nowStr,
      );
      await dbHelper.insert('products', product.toMap());

      final provider = InventoryProvider(dbHelper: dbHelper);
      await provider.loadInventory();

      final success = await provider.adjustStock(
        productId: 'prod_inv_02',
        adjustmentType: 'remove',
        amount: 3,
        reason: 'Damaged item removed',
      );

      expect(success, isTrue);
      expect(provider.products.firstWhere((p) => p.id == 'prod_inv_02').stockQuantity, equals(5));

      final movements = await provider.fetchStockMovements('prod_inv_02');
      expect(movements.length, equals(1));
      expect(movements.first.quantity, equals(-3));
      expect(movements.first.note, equals('Damaged item removed'));
    });

    test('3. Negative stock prevention blocks adjustment and returns error message', () async {
      final nowStr = DateTime.now().toIso8601String();
      final product = Product(
        id: 'prod_inv_03',
        name: 'Cotton Shirt',
        category: 'Shirts',
        price: 3200.0,
        cost: 1800.0,
        stockQuantity: 2,
        createdAt: nowStr,
        updatedAt: nowStr,
      );
      await dbHelper.insert('products', product.toMap());

      final provider = InventoryProvider(dbHelper: dbHelper);
      await provider.loadInventory();

      // Attempt to remove 5 when only 2 exist
      final success = await provider.adjustStock(
        productId: 'prod_inv_03',
        adjustmentType: 'remove',
        amount: 5,
        reason: 'Over-deduction attempt',
      );

      expect(success, isFalse);
      expect(provider.errorMessage, contains('cannot be less than zero'));

      // Verify stock quantity remains unchanged
      expect(provider.products.firstWhere((p) => p.id == 'prod_inv_03').stockQuantity, equals(2));
    });

    test('4. Stock status helper classifies OUT OF STOCK, LOW STOCK, and IN STOCK correctly', () {
      final provider = InventoryProvider(dbHelper: dbHelper);

      expect(provider.getStockStatus(0), equals('OUT OF STOCK'));
      expect(provider.getStockStatus(-1), equals('OUT OF STOCK'));
      expect(provider.getStockStatus(3), equals('LOW STOCK'));
      expect(provider.getStockStatus(5), equals('LOW STOCK'));
      expect(provider.getStockStatus(15), equals('IN STOCK'));
    });
  });
}
