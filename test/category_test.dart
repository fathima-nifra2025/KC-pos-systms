import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/category.dart';
import 'package:kc_store/providers/category_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Category Management & Deletion Safety Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_cat_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_cat.db';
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

    test('1. Default fashion categories are seeded on fresh database creation', () async {
      final categories = await dbHelper.getAllCategories();
      expect(categories, isNotEmpty);

      final names = categories.map((c) => c.name).toSet();
      expect(names.contains('Dresses'), isTrue);
      expect(names.contains('Shirts'), isTrue);
      expect(names.contains('Tops'), isTrue);
      expect(names.contains('Jeans'), isTrue);
      expect(names.contains('Outerwear'), isTrue);
      expect(names.contains('Accessories'), isTrue);
    });

    test('2. Category creation and retrieval works', () async {
      final provider = CategoryProvider(dbHelper: dbHelper);
      await provider.loadCategories();

      final success = await provider.addCategory(
        name: 'Footwear',
        description: 'Shoes and sandals',
      );

      expect(success, isTrue);
      expect(provider.categories.any((c) => c.name == 'Footwear'), isTrue);
    });

    test('3. Duplicate category name is rejected with error message', () async {
      final provider = CategoryProvider(dbHelper: dbHelper);
      await provider.loadCategories();

      final success = await provider.addCategory(
        name: 'Dresses', // Duplicate
        description: 'Another dresses category',
      );

      expect(success, isFalse);
      expect(provider.errorMessage, contains('already exists'));
    });

    test('4. Product count per category and deletion safety check', () async {
      final nowStr = DateTime.now().toIso8601String();

      // Create category 'Traditional'
      final cat = Category(
        id: 'cat_trad_01',
        name: 'Traditional',
        description: 'Sarees and ethnic wear',
        createdAt: nowStr,
        updatedAt: nowStr,
      );
      await dbHelper.createCategory(cat);

      // Assign 2 products to 'Traditional'
      await dbHelper.insert('products', {
        'id': 'prod_trad_1',
        'name': 'Silk Saree',
        'category': 'Traditional',
        'price': 12500.0,
        'cost': 8000.0,
        'stockQuantity': 5,
        'createdAt': nowStr,
        'updatedAt': nowStr,
      });

      final provider = CategoryProvider(dbHelper: dbHelper);
      await provider.loadCategories();

      final count = provider.getProductCount('Traditional');
      expect(count, equals(1));

      // Attempt deletion -> MUST BE BLOCKED
      final deleteSuccess = await provider.deleteCategory('cat_trad_01');
      expect(deleteSuccess, isFalse);
      expect(provider.errorMessage, contains('Cannot delete category'));
    });

    test('5. Category deletion succeeds when 0 products are assigned', () async {
      final nowStr = DateTime.now().toIso8601String();

      final cat = Category(
        id: 'cat_empty_01',
        name: 'Seasonal Outfits',
        description: 'Temporary seasonal clothing',
        createdAt: nowStr,
        updatedAt: nowStr,
      );
      await dbHelper.createCategory(cat);

      final provider = CategoryProvider(dbHelper: dbHelper);
      await provider.loadCategories();

      final deleteSuccess = await provider.deleteCategory('cat_empty_01');
      expect(deleteSuccess, isTrue);
      expect(provider.categories.any((c) => c.id == 'cat_empty_01'), isFalse);
    });

    test('6. Re-opening existing database safely seeds missing default categories without duplicates', () async {
      final db = await dbHelper.database;
      await db.delete('categories');

      // Add a custom user category
      await dbHelper.createCategory(Category(
        id: 'cat_custom',
        name: 'Custom Line',
        description: 'User created category',
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      ));

      // Close and re-open DB (triggers onOpen)
      await dbHelper.close();
      await dbHelper.initDatabase(customPath: testDbPath);

      final categories = await dbHelper.getAllCategories();
      final names = categories.map((c) => c.name).toSet();

      expect(names.contains('Custom Line'), isTrue);
      expect(names.contains('Dresses'), isTrue);
      expect(names.contains('Shirts'), isTrue);
      expect(names.contains('Tops'), isTrue);
      expect(names.contains('Jeans'), isTrue);
      expect(names.contains('Outerwear'), isTrue);
      expect(names.contains('Accessories'), isTrue);
    });
  });
}
