import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/expense.dart';
import '../models/product.dart';
import '../models/sale.dart';

class ReportsProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  bool _isLoading = false;
  String? _errorMessage;

  // Sales report data
  List<Sale> _rangeSales = [];
  double _totalRevenue = 0.0;
  double _totalDiscounts = 0.0;
  double _totalTax = 0.0;
  double _totalCost = 0.0;
  double _grossProfit = 0.0;
  Map<String, double> _salesByPaymentMethod = {};

  // Expense report data
  List<Expense> _rangeExpenses = [];
  double _totalExpenses = 0.0;
  Map<String, double> _expensesByCategory = {};

  // Inventory valuation data
  int _totalProducts = 0;
  int _totalUnitsInStock = 0;
  double _inventoryCostValue = 0.0;
  double _inventoryRetailValue = 0.0;
  List<Product> _lowStockItems = [];
  List<Product> _outOfStockItems = [];

  // Top products
  List<Map<String, dynamic>> _topSellers = [];

  ReportsProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Sale> get rangeSales => _rangeSales;
  double get totalRevenue => _totalRevenue;
  double get totalDiscounts => _totalDiscounts;
  double get totalTax => _totalTax;
  double get totalCost => _totalCost;
  double get grossProfit => _grossProfit;
  double get netProfit => _grossProfit - _totalExpenses;
  Map<String, double> get salesByPaymentMethod => _salesByPaymentMethod;

  List<Expense> get rangeExpenses => _rangeExpenses;
  double get totalExpenses => _totalExpenses;
  Map<String, double> get expensesByCategory => _expensesByCategory;

  int get totalProducts => _totalProducts;
  int get totalUnitsInStock => _totalUnitsInStock;
  double get inventoryCostValue => _inventoryCostValue;
  double get inventoryRetailValue => _inventoryRetailValue;
  double get inventoryPotentialProfit => _inventoryRetailValue - _inventoryCostValue;
  List<Product> get lowStockItems => _lowStockItems;
  List<Product> get outOfStockItems => _outOfStockItems;

  List<Map<String, dynamic>> get topSellers => _topSellers;

  void setDateRange(DateTime start, DateTime end) {
    _startDate = start;
    _endDate = end;
    loadAllReports();
  }

  Future<void> loadAllReports() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final startIso = DateTime(_startDate.year, _startDate.month, _startDate.day).toIso8601String();
      final endIso = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59).toIso8601String();

      // 1. Sales
      _rangeSales = await _dbHelper.getSalesByDateRange(startIso, endIso);
      _totalRevenue = 0.0;
      _totalDiscounts = 0.0;
      _totalTax = 0.0;
      _totalCost = 0.0;
      _salesByPaymentMethod = {};

      for (final sale in _rangeSales) {
        _totalRevenue += sale.totalAmount;
        _totalDiscounts += sale.discountAmount;
        _totalTax += sale.taxAmount;

        final method = sale.paymentMethod;
        _salesByPaymentMethod[method] = (_salesByPaymentMethod[method] ?? 0.0) + sale.totalAmount;

        for (final item in sale.items) {
          _totalCost += item.costPrice * item.quantity;
        }
      }
      _grossProfit = _totalRevenue - _totalCost;

      // 2. Expenses
      final expStartDate = '${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}';
      final expEndDate = '${_endDate.year}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.day.toString().padLeft(2, '0')}';

      _rangeExpenses = await _dbHelper.getExpensesByDateRange(expStartDate, expEndDate);
      _totalExpenses = 0.0;
      _expensesByCategory = {};

      for (final exp in _rangeExpenses) {
        _totalExpenses += exp.amount;
        _expensesByCategory[exp.category] = (_expensesByCategory[exp.category] ?? 0.0) + exp.amount;
      }

      // 3. Inventory Valuation
      final allProducts = await _dbHelper.getAllProducts();
      _totalProducts = allProducts.length;
      _totalUnitsInStock = 0;
      _inventoryCostValue = 0.0;
      _inventoryRetailValue = 0.0;
      _lowStockItems = [];
      _outOfStockItems = [];

      for (final p in allProducts) {
        _totalUnitsInStock += p.stockQuantity;
        _inventoryCostValue += p.cost * p.stockQuantity;
        _inventoryRetailValue += p.price * p.stockQuantity;

        if (p.stockQuantity <= 0) {
          _outOfStockItems.add(p);
        } else if (p.stockQuantity <= p.lowStockThreshold) {
          _lowStockItems.add(p);
        }
      }

      // 4. Top Sellers
      _topSellers = await _dbHelper.getTopSellingProducts(limit: 10);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to generate reports: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }
}
