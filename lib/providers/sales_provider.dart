import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/sale.dart';

class SalesProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Sale> _sales = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedPaymentMethod = 'All';

  SalesProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<Sale> get sales {
    return _sales.where((s) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          s.invoiceNumber.toLowerCase().contains(q) ||
          (s.customerName?.toLowerCase().contains(q) ?? false) ||
          (s.cashierName?.toLowerCase().contains(q) ?? false);

      final matchesPayment = _selectedPaymentMethod == 'All' ||
          s.paymentMethod.toLowerCase() == _selectedPaymentMethod.toLowerCase();

      bool matchesDate = true;
      if (_startDate != null) {
        final saleDate = DateTime.tryParse(s.timestamp);
        if (saleDate != null) {
          final start = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
          matchesDate = matchesDate && !saleDate.isBefore(start);
        }
      }
      if (_endDate != null) {
        final saleDate = DateTime.tryParse(s.timestamp);
        if (saleDate != null) {
          final end = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
          matchesDate = matchesDate && !saleDate.isAfter(end);
        }
      }

      return matchesQuery && matchesPayment && matchesDate;
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String get selectedPaymentMethod => _selectedPaymentMethod;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void setPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _startDate = null;
    _endDate = null;
    _selectedPaymentMethod = 'All';
    notifyListeners();
  }

  Future<void> loadSales() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sales = await _dbHelper.getAllSales();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load sales history: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Sale?> getSaleByInvoice(String invoiceNumber) async {
    try {
      return await _dbHelper.getSaleByInvoiceNumber(invoiceNumber);
    } catch (e) {
      _errorMessage = 'Invoice not found: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }
}
