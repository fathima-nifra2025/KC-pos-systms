import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/expense.dart';
import 'package:kc_store/providers/expense_provider.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Expense Management Unit Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_exp_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_exp.db';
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

    test('1. Create, filter by category, and calculate totals', () async {
      final provider = ExpenseProvider(dbHelper: dbHelper);
      await provider.loadExpenses();

      final today = DateTime.now().toIso8601String().substring(0, 10);
      final expense1 = Expense(
        id: 'exp_001',
        category: 'Store Rent',
        description: 'Monthly store rental',
        amount: 50000.0,
        date: today,
        createdAt: DateTime.now().toIso8601String(),
      );

      final expense2 = Expense(
        id: 'exp_002',
        category: 'Electricity & Utilities',
        description: 'CEB Power bill',
        amount: 8500.0,
        date: today,
        createdAt: DateTime.now().toIso8601String(),
      );

      await provider.addExpense(expense1);
      await provider.addExpense(expense2);

      expect(provider.expenses.length, equals(2));
      expect(provider.todayTotal, equals(58500.0));
      expect(provider.filteredTotalAmount, equals(58500.0));

      // Filter category
      provider.setSelectedCategory('Store Rent');
      expect(provider.expenses.length, equals(1));
      expect(provider.filteredTotalAmount, equals(50000.0));
    });
  });
}
