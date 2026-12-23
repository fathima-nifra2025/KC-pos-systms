import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/product.dart';
import 'package:kc_store/providers/pos_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('POS Module Unit Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_pos_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_pos.db';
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

    test('1. Add product to cart, adjust quantity, and verify subtotals', () {
      final pos = PosProvider(dbHelper: dbHelper);

      final product = Product(
        id: 'prod_test_1',
        name: 'Linen Dress',
        category: 'Dresses',
        price: 3000.0,
        cost: 1800.0,
        stockQuantity: 10,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );

      // Add 1
      final added = pos.addToCart(product);
      expect(added, isTrue);
      expect(pos.cart.length, equals(1));
      expect(pos.subtotal, equals(3000.0));
      expect(pos.totalItemCount, equals(1));

      // Update quantity to 3
      pos.updateQuantity(product.id, 3);
      expect(pos.cart.first.quantity, equals(3));
      expect(pos.subtotal, equals(9000.0));
      expect(pos.totalItemCount, equals(3));

      // Exceed stock
      pos.updateQuantity(product.id, 15);
      expect(pos.cart.first.quantity, equals(3)); // Unchanged
      expect(pos.errorMessage, contains('stock'));
    });

    test('2. Atomic checkout deducts stock and records stock movement', () async {
      final pos = PosProvider(dbHelper: dbHelper);
      final now = DateTime.now().toIso8601String();

      final product = Product(
        id: 'prod_test_2',
        name: 'Cotton Shirt',
        category: 'Shirts',
        price: 2000.0,
        cost: 1000.0,
        stockQuantity: 20,
        barcode: '1234567890',
        createdAt: now,
        updatedAt: now,
      );

      await dbHelper.createProduct(product);

      pos.addToCart(product, quantity: 2);
      pos.setPaymentMethod('Cash');
      pos.setAmountTendered(5000.0);

      expect(pos.grandTotal, equals(4000.0));
      expect(pos.changeGiven, equals(1000.0));

      final sale = await pos.checkout(
        cashierId: 'usr_test_cashier',
        cashierName: 'Cashier 1',
      );

      expect(sale, isNotNull);
      expect(sale!.totalAmount, equals(4000.0));
      expect(sale.amountTendered, equals(5000.0));
      expect(sale.changeGiven, equals(1000.0));

      // Verify product stock in DB deducted from 20 to 18
      final updatedProd = await dbHelper.getProductById('prod_test_2');
      expect(updatedProd!.stockQuantity, equals(18));

      // Verify stock movement created
      final movements = await dbHelper.getStockMovementsForProduct('prod_test_2');
      expect(movements.isNotEmpty, isTrue);
      expect(movements.first.movementType, equals('SALE'));
      expect(movements.first.quantity, equals(-2));
    });
  });
}
