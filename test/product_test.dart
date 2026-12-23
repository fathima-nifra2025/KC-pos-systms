import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/product.dart';
import 'package:kc_store/providers/product_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Product Management Module Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_prod_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_prod.db';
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

    test('1. Create product with clothing fields (brand, size, color) and query SQLite', () async {
      final provider = ProductProvider(dbHelper: dbHelper);
      await provider.loadProducts();

      final now = DateTime.now().toIso8601String();
      final product = Product(
        id: 'prod_001',
        name: 'Cotton Frock',
        category: 'Dresses',
        brand: 'KC Fashion',
        size: 'M',
        color: 'Black',
        price: 2500.0,
        cost: 1500.0,
        stockQuantity: 10,
        barcode: '890123456789',
        createdAt: now,
        updatedAt: now,
      );

      final success = await provider.addProduct(product);
      expect(success, isTrue);
      expect(provider.products.length, equals(1));
      expect(provider.products.first.name, equals('Cotton Frock'));
      expect(provider.products.first.size, equals('M'));
      expect(provider.products.first.color, equals('Black'));
    });

    test('2. Product search filtering by name and barcode', () async {
      final provider = ProductProvider(dbHelper: dbHelper);
      final now = DateTime.now().toIso8601String();

      await provider.addProduct(Product(
        id: 'p1',
        name: 'Formal Shirt',
        category: 'Shirts',
        price: 2200.0,
        cost: 1200.0,
        stockQuantity: 15,
        barcode: '111111',
        createdAt: now,
        updatedAt: now,
      ));

      await provider.addProduct(Product(
        id: 'p2',
        name: 'Denim Jeans',
        category: 'Jeans',
        price: 3500.0,
        cost: 2000.0,
        stockQuantity: 8,
        barcode: '222222',
        createdAt: now,
        updatedAt: now,
      ));

      provider.setSearchQuery('Shirt');
      expect(provider.products.length, equals(1));
      expect(provider.products.first.name, equals('Formal Shirt'));

      provider.setSearchQuery('222222');
      expect(provider.products.length, equals(1));
      expect(provider.products.first.name, equals('Denim Jeans'));
    });

    test('3. Duplicate barcode registration is rejected with error message', () async {
      final provider = ProductProvider(dbHelper: dbHelper);
      final now = DateTime.now().toIso8601String();

      await provider.addProduct(Product(
        id: 'p1',
        name: 'Item A',
        category: 'Dresses',
        price: 1000.0,
        cost: 500.0,
        stockQuantity: 5,
        barcode: 'BARCODE123',
        createdAt: now,
        updatedAt: now,
      ));

      final success = await provider.addProduct(Product(
        id: 'p2',
        name: 'Item B',
        category: 'Shirts',
        price: 1500.0,
        cost: 800.0,
        stockQuantity: 3,
        barcode: 'BARCODE123', // Duplicate
        createdAt: now,
        updatedAt: now,
      ));

      expect(success, isFalse);
      expect(provider.errorMessage, contains('already assigned'));
    });

    test('4. Update and Delete product operations work correctly', () async {
      final provider = ProductProvider(dbHelper: dbHelper);
      final now = DateTime.now().toIso8601String();

      final p = Product(
        id: 'p_temp',
        name: 'Old Name',
        category: 'Tops',
        price: 1000.0,
        cost: 500.0,
        stockQuantity: 5,
        createdAt: now,
        updatedAt: now,
      );

      await provider.addProduct(p);

      final updated = p.copyWith(name: 'New Name', price: 1200.0);
      final updateSuccess = await provider.updateProduct(updated);
      expect(updateSuccess, isTrue);
      expect(provider.products.firstWhere((item) => item.id == 'p_temp').name, equals('New Name'));

      final deleteSuccess = await provider.deleteProduct('p_temp');
      expect(deleteSuccess, isTrue);
      expect(provider.products.isEmpty, isTrue);
    });
  });
}
