import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/return_record.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';

class ReturnDraftItem {
  final SaleItem saleItem;
  int returnQuantity;
  double refundAmount;

  ReturnDraftItem({
    required this.saleItem,
    this.returnQuantity = 0,
    required this.refundAmount,
  });
}

class ReturnsProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<ReturnRecord> _returns = [];
  Sale? _searchedSale;
  List<ReturnDraftItem> _draftItems = [];
  String _reason = 'Customer exchange';
  bool _isLoading = false;
  String? _errorMessage;

  ReturnsProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<ReturnRecord> get returns => _returns;
  Sale? get searchedSale => _searchedSale;
  List<ReturnDraftItem> get draftItems => _draftItems;
  String get reason => _reason;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get totalRefundAmount {
    return _draftItems.fold(0.0, (sum, i) => sum + (i.refundAmount * i.returnQuantity));
  }

  int get totalReturnQuantity {
    return _draftItems.fold(0, (sum, i) => sum + i.returnQuantity);
  }

  void setReason(String newReason) {
    _reason = newReason;
    notifyListeners();
  }

  void updateDraftItemQuantity(int index, int quantity) {
    if (index >= 0 && index < _draftItems.length) {
      final maxQty = _draftItems[index].saleItem.quantity;
      if (quantity < 0) quantity = 0;
      if (quantity > maxQty) quantity = maxQty;
      _draftItems[index].returnQuantity = quantity;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchedSale = null;
    _draftItems = [];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadReturns() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _returns = await _dbHelper.getAllReturns();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load return records: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> searchSaleByInvoice(String invoiceNumber) async {
    if (invoiceNumber.trim().isEmpty) {
      _errorMessage = 'Please enter an invoice number';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sale = await _dbHelper.getSaleByInvoiceNumber(invoiceNumber.trim());
      if (sale == null) {
        _errorMessage = 'No invoice found matching "$invoiceNumber"';
        _searchedSale = null;
        _draftItems = [];
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _searchedSale = sale;
      _draftItems = sale.items.map((item) {
        final unitRefund = item.subtotal / item.quantity;
        return ReturnDraftItem(
          saleItem: item,
          returnQuantity: 0,
          refundAmount: unitRefund,
        );
      }).toList();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error searching invoice: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> processReturn({required String cashierId}) async {
    if (_searchedSale == null) {
      _errorMessage = 'No sale selected for return';
      notifyListeners();
      return false;
    }

    final itemsToReturn = _draftItems.where((i) => i.returnQuantity > 0).toList();
    if (itemsToReturn.isEmpty) {
      _errorMessage = 'Select at least 1 item to return';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final returnId = 'ret_${DateTime.now().millisecondsSinceEpoch}';
      final now = DateTime.now().toIso8601String();

      final returnItems = itemsToReturn.map((d) {
        return ReturnItem(
          id: 'ret_item_${DateTime.now().millisecondsSinceEpoch}_${d.saleItem.productId}',
          returnId: returnId,
          productId: d.saleItem.productId,
          productName: d.saleItem.productName,
          quantity: d.returnQuantity,
          refundAmount: d.refundAmount * d.returnQuantity,
        );
      }).toList();

      final returnRecord = ReturnRecord(
        id: returnId,
        saleId: _searchedSale!.id,
        invoiceNumber: _searchedSale!.invoiceNumber,
        totalRefund: totalRefundAmount,
        reason: _reason,
        timestamp: now,
        cashierId: cashierId,
        items: returnItems,
      );

      await _dbHelper.createReturnWithItems(
        returnRecord: returnRecord,
        items: returnItems,
      );

      clearSearch();
      await loadReturns();
      return true;
    } catch (e) {
      _errorMessage = 'Return processing failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
