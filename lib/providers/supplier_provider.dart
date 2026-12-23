import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/supplier.dart';

class SupplierProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Supplier> _suppliers = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';

  SupplierProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<Supplier> get suppliers {
    if (_searchQuery.trim().isEmpty) return _suppliers;
    final q = _searchQuery.trim().toLowerCase();
    return _suppliers.where((s) {
      return s.supplierName.toLowerCase().contains(q) ||
          (s.companyName?.toLowerCase().contains(q) ?? false) ||
          (s.phone?.toLowerCase().contains(q) ?? false) ||
          (s.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadSuppliers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _suppliers = await _dbHelper.getAllSuppliers();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load suppliers: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addSupplier(Supplier supplier) async {
    if (supplier.supplierName.trim().isEmpty) {
      _errorMessage = 'Supplier name is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.createSupplier(supplier);
      await loadSuppliers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add supplier: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateSupplier(Supplier supplier) async {
    if (supplier.supplierName.trim().isEmpty) {
      _errorMessage = 'Supplier name is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.updateSupplier(supplier);
      await loadSuppliers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update supplier: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSupplier(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.deleteSupplier(id);
      await loadSuppliers();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete supplier: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
