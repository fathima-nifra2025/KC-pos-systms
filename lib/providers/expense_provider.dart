import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/expense.dart';

class ExpenseProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Expense> _expenses = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  DateTime? _startDate;
  DateTime? _endDate;
  double _todayTotal = 0.0;

  ExpenseProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<Expense> get expenses {
    return _expenses.where((e) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          e.category.toLowerCase().contains(q) ||
          (e.description?.toLowerCase().contains(q) ?? false) ||
          (e.referenceNumber?.toLowerCase().contains(q) ?? false);

      final matchesCategory = _selectedCategory == 'All' ||
          e.category.toLowerCase() == _selectedCategory.toLowerCase();

      bool matchesDate = true;
      if (_startDate != null) {
        final expDate = DateTime.tryParse(e.date);
        if (expDate != null) {
          final start = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
          matchesDate = matchesDate && !expDate.isBefore(start);
        }
      }
      if (_endDate != null) {
        final expDate = DateTime.tryParse(e.date);
        if (expDate != null) {
          final end = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
          matchesDate = matchesDate && !expDate.isAfter(end);
        }
      }

      return matchesQuery && matchesCategory && matchesDate;
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  double get todayTotal => _todayTotal;

  double get filteredTotalAmount => expenses.fold(0.0, (sum, e) => sum + e.amount);

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  Future<void> loadExpenses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _expenses = await _dbHelper.getAllExpenses();
      _todayTotal = await _dbHelper.getTodayExpensesTotal();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load expenses: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addExpense(Expense expense) async {
    if (expense.category.trim().isEmpty) {
      _errorMessage = 'Expense category is required';
      notifyListeners();
      return false;
    }
    if (expense.amount <= 0) {
      _errorMessage = 'Expense amount must be greater than zero';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.createExpense(expense);
      await loadExpenses();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add expense: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateExpense(Expense expense) async {
    if (expense.category.trim().isEmpty) {
      _errorMessage = 'Expense category is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.updateExpense(expense);
      await loadExpenses();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update expense: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteExpense(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.deleteExpense(id);
      await loadExpenses();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete expense: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
