import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/customer.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../models/store_attributes.dart';

class CartItem {
  final Product product;
  final ProductVariant? variant;
  int quantity;
  double unitPrice;
  double discount; // discount in currency amount for the line

  CartItem({
    required this.product,
    this.variant,
    this.quantity = 1,
    required this.unitPrice,
    this.discount = 0.0,
  });

  String get key => variant != null ? '${product.id}__${variant!.id}' : product.id;

  String? get size => variant?.size ?? product.size;
  String? get color => variant?.color ?? product.color;
  String? get colorHex => variant?.colorHex ?? FashionDefaults.resolveColorHex(color);
  String? get sku => variant?.sku ?? product.sku;
  double get costPrice => variant?.costOverride ?? product.cost;
  int get availableStock => variant?.stockQuantity ?? product.stockQuantity;

  double get subtotal {
    final raw = (unitPrice * quantity) - discount;
    return raw > 0 ? raw : 0.0;
  }
}

class PosProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  final List<CartItem> _cart = [];
  Customer? _selectedCustomer;
  String _paymentMethod = 'Cash';
  double _amountTendered = 0.0;
  double _taxRate = 0.0;
  double _orderDiscount = 0.0;
  String? _notes;
  bool _isLoading = false;
  String? _errorMessage;
  Sale? _lastCompletedSale;

  PosProvider({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  List<CartItem> get cart => _cart;
  Customer? get selectedCustomer => _selectedCustomer;
  String get paymentMethod => _paymentMethod;
  double get amountTendered => _amountTendered;
  double get taxRate => _taxRate;
  double get orderDiscount => _orderDiscount;
  String? get notes => _notes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Sale? get lastCompletedSale => _lastCompletedSale;

  int get totalItemCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _cart.fold(0.0, (sum, item) => sum + item.subtotal);

  double get taxableAmount {
    final base = subtotal - _orderDiscount;
    return base > 0 ? base : 0.0;
  }

  double get taxAmount => taxableAmount * (_taxRate / 100.0);

  double get grandTotal {
    final total = taxableAmount + taxAmount;
    return total > 0 ? total : 0.0;
  }

  double get changeGiven {
    if (_paymentMethod != 'Cash') return 0.0;
    final change = _amountTendered - grandTotal;
    return change > 0 ? change : 0.0;
  }

  Future<void> loadDefaultTaxRate() async {
    try {
      final raw = await _dbHelper.getSetting('taxRate');
      if (raw != null) {
        _taxRate = double.tryParse(raw) ?? 0.0;
        notifyListeners();
      }
    } catch (_) {}
  }

  void setCustomer(Customer? customer) {
    _selectedCustomer = customer;
    notifyListeners();
  }

  void setPaymentMethod(String method) {
    _paymentMethod = method;
    if (method != 'Cash') {
      _amountTendered = grandTotal;
    }
    notifyListeners();
  }

  void setAmountTendered(double amount) {
    _amountTendered = amount;
    notifyListeners();
  }

  void setTaxRate(double rate) {
    _taxRate = rate < 0 ? 0.0 : rate;
    notifyListeners();
  }

  void setOrderDiscount(double discount) {
    _orderDiscount = discount < 0 ? 0.0 : discount;
    if (_paymentMethod != 'Cash') {
      _amountTendered = grandTotal;
    }
    notifyListeners();
  }

  void applyOrderDiscountPercent(double percent) {
    final clamped = percent.clamp(0.0, 100.0);
    setOrderDiscount(subtotal * (clamped / 100.0));
  }

  void setNotes(String? notes) {
    _notes = notes;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  int _findCartIndex(String keyOrProductId) {
    final byKey = _cart.indexWhere((item) => item.key == keyOrProductId);
    if (byKey >= 0) return byKey;
    return _cart.indexWhere((item) => item.product.id == keyOrProductId);
  }

  /// Adds a product (and optional specific size/color variant) to the cart with stock validation
  bool addToCart(Product product, {ProductVariant? variant, int quantity = 1}) {
    if (!product.isActive) {
      _errorMessage = '${product.name} is inactive and cannot be sold.';
      notifyListeners();
      return false;
    }
    if (variant != null && !variant.isActive) {
      _errorMessage = '${product.name} (${variant.displayLabel}) is inactive.';
      notifyListeners();
      return false;
    }

    final availableStock = variant?.stockQuantity ?? product.stockQuantity;
    final targetKey = variant != null ? '${product.id}__${variant.id}' : product.id;
    final existingIndex = _cart.indexWhere((item) => item.key == targetKey);

    if (existingIndex >= 0) {
      final currentQty = _cart[existingIndex].quantity;
      if (currentQty + quantity > availableStock) {
        _errorMessage = 'Cannot add more. Only $availableStock in stock.';
        notifyListeners();
        return false;
      }
      _cart[existingIndex].quantity += quantity;
    } else {
      if (availableStock < quantity) {
        final label = variant != null ? '${product.name} (${variant.displayLabel})' : product.name;
        _errorMessage = '$label is out of stock!';
        notifyListeners();
        return false;
      }
      _cart.add(
        CartItem(
          product: product,
          variant: variant,
          quantity: quantity,
          unitPrice: variant?.priceOverride ?? product.price,
          discount: product.discount * quantity,
        ),
      );
    }

    _errorMessage = null;
    if (_paymentMethod != 'Cash') {
      _amountTendered = grandTotal;
    }
    notifyListeners();
    return true;
  }

  /// Updates quantity of an item in the cart by cartKey or productId
  void updateQuantity(String keyOrProductId, int newQuantity) {
    final index = _findCartIndex(keyOrProductId);
    if (index >= 0) {
      if (newQuantity <= 0) {
        _cart.removeAt(index);
      } else {
        final item = _cart[index];
        final available = item.availableStock;
        if (newQuantity > available) {
          _errorMessage = 'Cannot exceed available stock ($available).';
          notifyListeners();
          return;
        }
        item.quantity = newQuantity;
      }
      _errorMessage = null;
      if (_paymentMethod != 'Cash') {
        _amountTendered = grandTotal;
      }
      notifyListeners();
    }
  }

  /// Sets discount for a specific cart line item
  void setItemDiscount(String keyOrProductId, double discount) {
    final index = _findCartIndex(keyOrProductId);
    if (index >= 0) {
      _cart[index].discount = discount < 0 ? 0.0 : discount;
      if (_paymentMethod != 'Cash') {
        _amountTendered = grandTotal;
      }
      notifyListeners();
    }
  }

  /// Removes an item from the cart
  void removeFromCart(String keyOrProductId) {
    final index = _findCartIndex(keyOrProductId);
    if (index >= 0) {
      _cart.removeAt(index);
      if (_paymentMethod != 'Cash') {
        _amountTendered = grandTotal;
      }
      notifyListeners();
    }
  }

  /// Empties the cart
  void clearCart() {
    _cart.clear();
    _selectedCustomer = null;
    _amountTendered = 0.0;
    _orderDiscount = 0.0;
    _notes = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Checks if code matches a specific variant barcode/SKU first, then product barcode/SKU
  ({Product product, ProductVariant? variant})? matchBarcodeOrSku(
    String code,
    List<Product> availableProducts,
  ) {
    final query = code.trim().toLowerCase();
    if (query.isEmpty) return null;

    // 1. Exact match on variant barcode / SKU
    for (final p in availableProducts) {
      for (final v in p.variants) {
        if ((v.barcode != null && v.barcode!.toLowerCase() == query) ||
            (v.sku != null && v.sku!.toLowerCase() == query)) {
          return (product: p, variant: v);
        }
      }
    }

    // 2. Match on parent product barcode / SKU
    for (final p in availableProducts) {
      if ((p.barcode != null && p.barcode!.toLowerCase() == query) ||
          (p.sku != null && p.sku!.toLowerCase() == query)) {
        return (product: p, variant: null);
      }
    }
    return null;
  }

  /// Scans barcode or SKU and immediately adds product (or matching variant) to cart
  Future<bool> scanBarcodeOrSku(String code, List<Product> availableProducts) async {
    final query = code.trim().toLowerCase();
    if (query.isEmpty) return false;

    final match = matchBarcodeOrSku(code, availableProducts);
    if (match != null) {
      if (match.variant != null) {
        return addToCart(match.product, variant: match.variant);
      }
      if (match.product.variants.isNotEmpty) {
        final inStock = match.product.variants.where((v) => v.isActive && v.stockQuantity > 0).toList();
        if (inStock.isNotEmpty) {
          return addToCart(match.product, variant: inStock.first);
        }
        _errorMessage = '${match.product.name} is out of stock across all sizes & colors!';
        notifyListeners();
        return false;
      }
      return addToCart(match.product);
    }

    // Fallback to direct SQLite query
    final directVariant = await _dbHelper.getVariantByBarcodeOrSku(code.trim());
    if (directVariant != null) {
      final parent = await _dbHelper.getProductById(directVariant.productId);
      if (parent != null) {
        return addToCart(parent, variant: directVariant);
      }
    }

    final directProduct = await _dbHelper.getProductByBarcode(code.trim());
    if (directProduct != null) {
      if (directProduct.variants.isNotEmpty) {
        final inStock = directProduct.variants.where((v) => v.isActive && v.stockQuantity > 0).toList();
        if (inStock.isNotEmpty) {
          return addToCart(directProduct, variant: inStock.first);
        }
      }
      return addToCart(directProduct);
    }

    _errorMessage = 'No product found with barcode/SKU: "$code"';
    notifyListeners();
    return false;
  }

  /// Completes checkout with atomic SQLite transaction
  Future<Sale?> checkout({
    required String cashierId,
    required String cashierName,
  }) async {
    if (_cart.isEmpty) {
      _errorMessage = 'Cart is empty.';
      notifyListeners();
      return null;
    }

    if (_paymentMethod == 'Cash' && _amountTendered < grandTotal) {
      _errorMessage = 'Amount tendered is less than grand total.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saleId = DBHelper.generateId('sale');
      final invoiceNumber = await _dbHelper.generateInvoiceNumber();
      final now = DateTime.now().toIso8601String();

      final saleItems = _cart.map((item) {
        return SaleItem(
          id: DBHelper.generateId('item'),
          saleId: saleId,
          productId: item.product.id,
          variantId: item.variant?.id,
          productName: item.product.name,
          unitPrice: item.unitPrice,
          costPrice: item.costPrice,
          quantity: item.quantity,
          subtotal: item.subtotal,
          sku: item.sku,
          size: item.size,
          color: item.color,
          discount: item.discount,
        );
      }).toList();

      final sale = Sale(
        id: saleId,
        invoiceNumber: invoiceNumber,
        customerId: _selectedCustomer?.id,
        customerName: _selectedCustomer?.name,
        totalAmount: grandTotal,
        taxAmount: taxAmount,
        discountAmount: _orderDiscount + _cart.fold(0.0, (s, i) => s + i.discount),
        paymentMethod: _paymentMethod,
        amountTendered: _paymentMethod == 'Cash' ? _amountTendered : grandTotal,
        changeGiven: changeGiven,
        timestamp: now,
        cashierId: cashierId,
        cashierName: cashierName,
        notes: _notes,
        items: saleItems,
      );

      await _dbHelper.createSaleWithItems(sale: sale, items: saleItems);

      _lastCompletedSale = sale;
      clearCart();
      _isLoading = false;
      notifyListeners();
      return sale;
    } catch (e) {
      _errorMessage = 'Checkout failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }
}
