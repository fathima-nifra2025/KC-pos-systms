import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/product.dart';
import 'package:kc_store/models/sale.dart';
import 'package:kc_store/models/sale_item.dart';
import 'package:kc_store/providers/returns_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Returns & Refunds Unit Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_ret_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_ret.db';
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

    test('1. Return item restores stock and records audit log', () async {
      final now = DateTime.now().toIso8601String();

      // Create product with initial stock 10
      final product = Product(
        id: 'prod_ret_1',
        name: 'Pleated Skirt',
        category: 'Skirts',
        price: 3000.0,
        cost: 1500.0,
        stockQuantity: 10,
        createdAt: now,
        updatedAt: now,
      );
      await dbHelper.createProduct(product);

      // Create a sale that bought 2 items (so stock becomes 8)
      final saleItem = SaleItem(
        id: 'item_1',
        saleId: 'sale_ret_1',
        productId: 'prod_ret_1',
        productName: 'Pleated Skirt',
        unitPrice: 3000.0,
        costPrice: 1500.0,
        quantity: 2,
        subtotal: 6000.0,
      );

      final sale = Sale(
        id: 'sale_ret_1',
        invoiceNumber: 'INV-TEST-0001',
        totalAmount: 6000.0,
        taxAmount: 0.0,
        discountAmount: 0.0,
        paymentMethod: 'Cash',
        amountTendered: 6000.0,
        changeGiven: 0.0,
        timestamp: now,
        items: [saleItem],
      );

      await dbHelper.createSaleWithItems(sale: sale, items: [saleItem]);

      // Stock should now be 8
      var dbProd = await dbHelper.getProductById('prod_ret_1');
      expect(dbProd!.stockQuantity, equals(8));

      // Now use ReturnsProvider to return 1 item
      final returnsProvider = ReturnsProvider(dbHelper: dbHelper);
      final found = await returnsProvider.searchSaleByInvoice('INV-TEST-0001');
      expect(found, isTrue);
      expect(returnsProvider.draftItems.length, equals(1));

      returnsProvider.updateDraftItemQuantity(0, 1);
      expect(returnsProvider.totalReturnQuantity, equals(1));
      expect(returnsProvider.totalRefundAmount, equals(3000.0));

      final processed = await returnsProvider.processReturn(cashierId: 'cashier_admin');
      expect(processed, isTrue);

      // Verify stock restored from 8 to 9
      dbProd = await dbHelper.getProductById('prod_ret_1');
      expect(dbProd!.stockQuantity, equals(9));

      // Verify movement recorded
      final movements = await dbHelper.getStockMovementsForProduct('prod_ret_1');
      expect(movements.any((m) => m.movementType == 'RETURN'), isTrue);
    });
  });
}
