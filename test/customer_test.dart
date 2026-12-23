import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/customer.dart';
import 'package:kc_store/providers/customer_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Customer Management Unit Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_cust_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_cust.db';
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

    test('1. Create, search, update, and delete customer in SQLite', () async {
      final provider = CustomerProvider(dbHelper: dbHelper);
      await provider.loadCustomers();

      final now = DateTime.now().toIso8601String();
      final customer = Customer(
        id: 'cust_001',
        name: 'Nimali Fernando',
        phone: '+94 71 234 5678',
        email: 'nimali@example.com',
        address: 'Galle Road, Colombo 03',
        createdAt: now,
        updatedAt: now,
      );

      // Create
      final addSuccess = await provider.addCustomer(customer);
      expect(addSuccess, isTrue);
      expect(provider.customers.length, equals(1));
      expect(provider.customers.first.name, equals('Nimali Fernando'));

      // Search
      provider.setSearchQuery('Nimali');
      expect(provider.customers.length, equals(1));
      provider.setSearchQuery('NonExistent');
      expect(provider.customers.isEmpty, isTrue);
      provider.setSearchQuery('');

      // Update
      final updatedCustomer = customer.copyWith(phone: '+94 77 999 8888');
      final updateSuccess = await provider.updateCustomer(updatedCustomer);
      expect(updateSuccess, isTrue);
      expect(provider.customers.first.phone, equals('+94 77 999 8888'));

      // Delete
      final deleteSuccess = await provider.deleteCustomer(customer.id);
      expect(deleteSuccess, isTrue);
      expect(provider.customers.isEmpty, isTrue);
    });
  });
}
