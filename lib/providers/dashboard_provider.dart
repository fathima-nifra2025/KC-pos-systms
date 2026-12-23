import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';

class DashboardProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  double _todayRevenue = 0.0;
  int _todayTransactions = 0;
  int _totalProducts = 0;
  int _lowStockProducts = 0;
  int _outOfStockProducts = 0;
  int _totalCustomers = 0;
  int _totalSuppliers = 0;
  double _grossProfit = 0.0;
  double _netProfit = 0.0;
  double _totalExpenses = 0.0;
  double _taxRate = 0.0;
  List<Map<String, dynamic>> _topSellingProducts = [];
  List<Map<String, dynamic>> _recentSales = [];
  List<Map<String, dynamic>> _lowStockAlerts = [];
  List<Map<String, dynamic>> _departmentBreakdown = [];

  bool _isLoading = false;
  String? _errorMessage;
  String _currency = 'LKR';

  DashboardProvider({DBHelper? dbHelper})
      : _dbHelper = dbHelper ?? DBHelper();

  double get todayRevenue => _todayRevenue;
  int get todayTransactions => _todayTransactions;
  int get totalProducts => _totalProducts;
  int get lowStockProducts => _lowStockProducts;
  int get outOfStockProducts => _outOfStockProducts;
  int get totalCustomers => _totalCustomers;
  int get totalSuppliers => _totalSuppliers;
  double get grossProfit => _grossProfit;
  double get netProfit => _netProfit;
  double get totalExpenses => _totalExpenses;
  double get taxRate => _taxRate;
  List<Map<String, dynamic>> get topSellingProducts => _topSellingProducts;
  List<Map<String, dynamic>> get recentSales => _recentSales;
  List<Map<String, dynamic>> get lowStockAlerts => _lowStockAlerts;
  List<Map<String, dynamic>> get departmentBreakdown => _departmentBreakdown;
  int get lowStockAlertCount => _lowStockAlerts.length;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get currency => _currency;

  /// Loads real metrics from SQLite database
  Future<void> loadDashboardMetrics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Currency, tax & threshold settings
      final settingsRows = await _dbHelper.query('settings');
      final settingsMap = <String, String>{};
      for (final row in settingsRows) {
        settingsMap[row['key'] as String] = row['value'] as String;
      }

      _currency = settingsMap['currency'] ?? 'LKR';
      _taxRate = double.tryParse(settingsMap['taxRate'] ?? '0') ?? 0.0;
      final threshold = int.tryParse(settingsMap['lowStockThreshold'] ?? '5') ?? 5;

      // 2. Today's Revenue & Transactions
      _todayRevenue = await _dbHelper.getTodayRevenue();
      _todayTransactions = await _dbHelper.getTodayTransactionCount();

      // 3. Products & Variant Stock Alerts
      _totalProducts = await _dbHelper.getTotalProductsCount();
      _lowStockProducts = await _dbHelper.getLowStockCount(threshold: threshold);
      _outOfStockProducts = await _dbHelper.getOutOfStockCount();
      _lowStockAlerts = await _dbHelper.getLowStockAlerts(defaultThreshold: threshold);

      // 4. Customer & Supplier count
      _totalCustomers = await _dbHelper.getTotalCustomersCount();
      _totalSuppliers = await _dbHelper.getTotalSuppliersCount();

      // 5. Profit and expenses
      _grossProfit = await _dbHelper.getTodayGrossProfit();
      _totalExpenses = await _dbHelper.getTodayExpensesTotal();
      _netProfit = _grossProfit - _totalExpenses;

      // 6. Top sellers, Recent Sales & Department Mix (last 30 days)
      _topSellingProducts = await _dbHelper.getTopSellingProducts(limit: 5);
      _recentSales = await _dbHelper.getRecentSales(limit: 6);

      final now = DateTime.now();
      final monthAgo = now.subtract(const Duration(days: 30)).toIso8601String();
      _departmentBreakdown = await _dbHelper.getSalesByCategoryAndDepartment(
        startIso: monthAgo,
        endIso: DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String(),
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load dashboard metrics: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> seedDemoCatalog() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _dbHelper.seedFashionDemoCatalog();
      await loadDashboardMetrics();
    } catch (e) {
      _errorMessage = 'Failed to seed fashion catalog: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes dashboard metrics
  Future<void> refresh() async {
    await loadDashboardMetrics();
  }
}
