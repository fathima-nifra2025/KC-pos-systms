import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/product.dart';
import '../models/product_variant.dart';

class ProductProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Product> _products = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedGender = 'All';
  bool _showOnlyActive = false;

  ProductProvider({DBHelper? dbHelper})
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
          (p.material?.toLowerCase().contains(q) ?? false) ||
          (p.color?.toLowerCase().contains(q) ?? false) ||
          (p.size?.toLowerCase().contains(q) ?? false) ||
          p.variants.any(
            (v) =>
                v.size.toLowerCase().contains(q) ||
                v.color.toLowerCase().contains(q) ||
                (v.barcode?.toLowerCase().contains(q) ?? false) ||
                (v.sku?.toLowerCase().contains(q) ?? false),
          );

      final matchesCategory = _selectedCategory == 'All' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();

      final matchesGender = _selectedGender == 'All' ||
          (p.gender?.toLowerCase() == _selectedGender.toLowerCase());

      final matchesActive = !_showOnlyActive || p.isActive;

      return matchesSearch && matchesCategory && matchesGender && matchesActive;
    }).toList();
  }

  List<Product> get allRawProducts => _products;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedGender => _selectedGender;
  bool get showOnlyActive => _showOnlyActive;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSelectedGender(String gender) {
    _selectedGender = gender;
    notifyListeners();
  }

  void setShowOnlyActive(bool onlyActive) {
    _showOnlyActive = onlyActive;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Loads products and their size/color variants from SQLite database
  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _dbHelper.getAllProducts();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load products: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> _validateProductAndVariants(
    Product product,
    List<ProductVariant> variants, {
    String? excludingProductId,
  }) async {
    if (product.name.trim().isEmpty) {
      return 'Product name is required';
    }

    if (product.barcode != null && product.barcode!.trim().isNotEmpty) {
      final existing = await _dbHelper.getProductByBarcode(product.barcode!.trim());
      if (existing != null && existing.id != excludingProductId) {
        return 'Barcode "${product.barcode}" is already assigned to "${existing.name}"';
      }
    }

    if (product.sku != null && product.sku!.trim().isNotEmpty) {
      final existingSku = await _dbHelper.getProductBySku(product.sku!.trim());
      if (existingSku != null && existingSku.id != excludingProductId) {
        return 'SKU "${product.sku}" is already assigned to "${existingSku.name}"';
      }
    }

    final seenVariantKeys = <String>{};
    final seenBarcodes = <String>{};
    for (final v in variants) {
      final key = '${v.size.trim().toUpperCase()}__${v.color.trim().toLowerCase()}';
      if (!seenVariantKeys.add(key)) {
        return 'Duplicate variant combination: ${v.size} / ${v.color}';
      }
      if (v.barcode != null && v.barcode!.trim().isNotEmpty) {
        final code = v.barcode!.trim().toLowerCase();
        if (!seenBarcodes.add(code)) {
          return 'Duplicate variant barcode: ${v.barcode}';
        }
        final existingVar = await _dbHelper.getVariantByBarcodeOrSku(v.barcode!.trim());
        if (existingVar != null && existingVar.productId != excludingProductId) {
          return 'Variant barcode "${v.barcode}" is already assigned to another product';
        }
      }
    }
    return null;
  }

  /// Adds a new clothing product to SQLite (with optional size/color variants)
  Future<bool> addProduct(Product product, {List<ProductVariant>? variants}) async {
    final targetVariants = variants ?? product.variants;
    final validationError = await _validateProductAndVariants(product, targetVariants);
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (targetVariants.isNotEmpty) {
        await _dbHelper.saveProductWithVariants(product, targetVariants);
      } else {
        await _dbHelper.createProduct(product);
      }
      await loadProducts();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add product: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates an existing product and its size/color variants in SQLite
  Future<bool> updateProduct(Product product, {List<ProductVariant>? variants}) async {
    final targetVariants = variants ?? product.variants;
    final validationError = await _validateProductAndVariants(
      product,
      targetVariants,
      excludingProductId: product.id,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = product.copyWith(
        updatedAt: DateTime.now().toIso8601String(),
      );
      await _dbHelper.updateProductWithVariants(updated, targetVariants);
      await loadProducts();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update product: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Deletes a product by ID
  Future<bool> deleteProduct(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.deleteProduct(id);
      await loadProducts();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete product: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
