import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/customer.dart';
import '../models/sale.dart';

class CustomerProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Customer> _customers = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  List<Sale> _selectedCustomerHistory = [];

  CustomerProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<Customer> get customers {
    if (_searchQuery.trim().isEmpty) return _customers;
    final q = _searchQuery.trim().toLowerCase();
    return _customers.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  List<Sale> get selectedCustomerHistory => _selectedCustomerHistory;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadCustomers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _customers = await _dbHelper.getAllCustomers();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load customers: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addCustomer(Customer customer) async {
    if (customer.name.trim().isEmpty) {
      _errorMessage = 'Customer name is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.createCustomer(customer);
      await loadCustomers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add customer: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCustomer(Customer customer) async {
    if (customer.name.trim().isEmpty) {
      _errorMessage = 'Customer name is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.updateCustomer(customer);
      await loadCustomers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update customer: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCustomer(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.deleteCustomer(id);
      await loadCustomers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete customer: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadPurchaseHistory(String customerId) async {
    try {
      _selectedCustomerHistory = await _dbHelper.getCustomerPurchaseHistory(customerId);
      notifyListeners();
    } catch (e) {
      _selectedCustomerHistory = [];
      _errorMessage = 'Failed to load purchase history: ${e.toString()}';
      notifyListeners();
    }
  }
}
