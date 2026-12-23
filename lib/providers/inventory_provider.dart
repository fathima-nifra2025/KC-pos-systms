import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/stock_movement.dart';

class InventoryEntry {
  final Product product;
  final ProductVariant? variant;

  const InventoryEntry({required this.product, this.variant});

  String get id => variant?.id ?? product.id;
  String get sizeLabel => variant?.size ?? product.size ?? 'Standard';
  String get colorLabel => variant?.color ?? product.color ?? '—';
  String? get colorHex => variant?.colorHex;
  String? get sku => variant?.sku ?? product.sku;
  String? get barcode => variant?.barcode ?? product.barcode;
  int get stockQuantity => variant?.stockQuantity ?? product.stockQuantity;
  int get threshold => variant?.lowStockThreshold ?? product.lowStockThreshold;
  double get price => variant?.priceOverride ?? product.price;
}

class InventoryProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Product> _products = [];
  int _lowStockThreshold = 5;
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _stockFilter = 'All'; // 'All', 'Low Stock', 'Out of Stock'

  InventoryProvider({DBHelper? dbHelper})
      : _dbHelper = dbHelper ?? DBHelper();

  List<Product> get products {
    return _products.where((p) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          (p.brand?.toLowerCase().contains(q) ?? false) ||
          (p.barcode?.toLowerCase().contains(q) ?? false) ||
          (p.sku?.toLowerCase().contains(q) ?? false) ||
          p.variants.any(
            (v) =>
                v.size.toLowerCase().contains(q) ||
                v.color.toLowerCase().contains(q) ||
                (v.barcode?.toLowerCase().contains(q) ?? false) ||
                (v.sku?.toLowerCase().contains(q) ?? false),
          );

      final matchesCategory = _selectedCategory == 'All' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();

      return matchesSearch && matchesCategory;
    }).toList();
  }

  /// Flattened size x color inventory entries for granular stock tracking & alerts
  List<InventoryEntry> get entries {
    final list = <InventoryEntry>[];
    final q = _searchQuery.trim().toLowerCase();

    for (final p in _products) {
      final matchesCategory = _selectedCategory == 'All' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();
      if (!matchesCategory) continue;

      if (p.variants.isNotEmpty) {
        for (final v in p.variants) {
          final matchesSearch = q.isEmpty ||
              p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q) ||
              v.size.toLowerCase().contains(q) ||
              v.color.toLowerCase().contains(q) ||
              (v.sku?.toLowerCase().contains(q) ?? false) ||
              (v.barcode?.toLowerCase().contains(q) ?? false);
          if (!matchesSearch) continue;
          final entry = InventoryEntry(product: p, variant: v);
          if (_matchesStockFilter(entry.stockQuantity, entry.threshold)) {
            list.add(entry);
          }
        }
      } else {
        final matchesSearch = q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            (p.brand?.toLowerCase().contains(q) ?? false) ||
            (p.barcode?.toLowerCase().contains(q) ?? false) ||
            (p.sku?.toLowerCase().contains(q) ?? false);
        if (!matchesSearch) continue;
        final entry = InventoryEntry(product: p);
        if (_matchesStockFilter(entry.stockQuantity, entry.threshold)) {
          list.add(entry);
        }
      }
    }
    return list;
  }

  bool _matchesStockFilter(int qty, int threshold) {
    final effThreshold = threshold > 0 ? threshold : _lowStockThreshold;
    if (_stockFilter == 'Out of Stock') return qty <= 0;
    if (_stockFilter == 'Low Stock') return qty <= effThreshold;
    return true;
  }

  int get lowStockAlertCount {
    int count = 0;
    for (final p in _products) {
      if (p.variants.isNotEmpty) {
        for (final v in p.variants) {
          final thresh = v.lowStockThreshold > 0 ? v.lowStockThreshold : _lowStockThreshold;
          if (v.stockQuantity <= thresh) count++;
        }
      } else {
        final thresh = p.lowStockThreshold > 0 ? p.lowStockThreshold : _lowStockThreshold;
        if (p.stockQuantity <= thresh) count++;
      }
    }
    return count;
  }

  int get lowStockThreshold => _lowStockThreshold;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get stockFilter => _stockFilter;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setStockFilter(String filter) {
    _stockFilter = filter;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String getStockStatus(int stockQuantity, {int? threshold}) {
    final effThreshold = threshold ?? _lowStockThreshold;
    if (stockQuantity <= 0) {
      return 'OUT OF STOCK';
    } else if (stockQuantity <= effThreshold) {
      return 'LOW STOCK';
    } else {
      return 'IN STOCK';
    }
  }

  Future<void> loadInventory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final thresholdSetting = await _dbHelper.query(
        'settings',
        where: 'key = ?',
        whereArgs: ['lowStockThreshold'],
      );
      if (thresholdSetting.isNotEmpty && thresholdSetting.first['value'] != null) {
        _lowStockThreshold = int.tryParse(thresholdSetting.first['value'] as String) ?? 5;
      }

      _products = await _dbHelper.getAllProducts();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load inventory: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Performs stock adjustment for a product or specific size/color variant
  Future<bool> adjustStock({
    required String productId,
    String? variantId,
    required String adjustmentType, // 'add', 'remove', 'set'
    required int amount,
    String? reason,
  }) async {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) {
      _errorMessage = 'Product not found';
      notifyListeners();
      return false;
    }

    final product = _products[index];
    int currentStock = product.stockQuantity;
    String? variantLabel;

    if (variantId != null) {
      final variant = product.variants.where((v) => v.id == variantId).firstOrNull;
      if (variant == null) {
        _errorMessage = 'Variant not found';
        notifyListeners();
        return false;
      }
      currentStock = variant.stockQuantity;
      variantLabel = '${variant.size} • ${variant.color}';
    }

    int newStock = currentStock;
    int delta = 0;
    String movementType = 'ADJUSTMENT';

    if (adjustmentType == 'add') {
      newStock = currentStock + amount;
      delta = amount;
      movementType = 'RESTOCK';
    } else if (adjustmentType == 'remove') {
      newStock = currentStock - amount;
      delta = -amount;
      movementType = 'ADJUSTMENT';
    } else if (adjustmentType == 'set') {
      newStock = amount;
      delta = amount - currentStock;
      movementType = 'ADJUSTMENT';
    }

    if (newStock < 0) {
      _errorMessage = 'Stock quantity cannot be less than zero';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final baseNote = reason?.trim().isEmpty == true ? null : reason?.trim();
      final fullNote = variantLabel != null
          ? (baseNote != null ? '[$variantLabel] $baseNote' : '[$variantLabel] Stock Adjustment')
          : baseNote;

      await _dbHelper.adjustProductStock(
        productId: productId,
        variantId: variantId,
        newStockQuantity: newStock,
        movementType: movementType,
        quantityDelta: delta,
        note: fullNote,
      );

      await loadInventory();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to adjust stock: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<StockMovement>> fetchStockMovements(String productId) async {
    try {
      return await _dbHelper.getStockMovementsForProduct(productId);
    } catch (_) {
      return [];
    }
  }
}
