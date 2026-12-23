import 'package:flutter/foundation.dart' hide Category;
import '../database/db_helper.dart';
import '../models/category.dart';
import '../models/store_attributes.dart';

class CategoryProvider with ChangeNotifier {
  final DBHelper _dbHelper;

  List<Category> _categories = [];
  List<FashionSize> _sizes = [];
  List<FashionColor> _colors = [];
  Map<String, int> _categoryProductCounts = {};
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';

  CategoryProvider({DBHelper? dbHelper})
      : _dbHelper = dbHelper ?? DBHelper();

  List<Category> get categories {
    if (_searchQuery.trim().isEmpty) {
      return _categories;
    }
    final q = _searchQuery.trim().toLowerCase();
    return _categories.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.description?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<FashionSize> get sizes => _sizes;
  List<FashionColor> get colors => _colors;
  Map<String, int> get categoryProductCounts => _categoryProductCounts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  int getProductCount(String categoryName) {
    return _categoryProductCounts[categoryName.trim().toLowerCase()] ?? 0;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Loads categories, sizes, colors, and product counts from SQLite
  Future<void> loadCategories() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _categories = await _dbHelper.getAllCategories();
      _sizes = await _dbHelper.getAllSizes();
      _colors = await _dbHelper.getAllColors();
      _categoryProductCounts = await _dbHelper.getAllCategoryProductCounts();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load categories: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a new category with duplicate name validation
  Future<bool> addCategory({required String name, String? description}) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      _errorMessage = 'Category name is required';
      notifyListeners();
      return false;
    }

    final existing = await _dbHelper.getCategoryByName(cleanName);
    if (existing != null) {
      _errorMessage = 'A category named "$cleanName" already exists';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now().toIso8601String();
      final newCategory = Category(
        id: DBHelper.generateId('cat'),
        name: cleanName,
        description: description?.trim().isEmpty == true ? null : description?.trim(),
        createdAt: now,
        updatedAt: now,
      );

      await _dbHelper.createCategory(newCategory);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add category: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates an existing category with duplicate name validation
  Future<bool> updateCategory(Category category) async {
    final cleanName = category.name.trim();
    if (cleanName.isEmpty) {
      _errorMessage = 'Category name is required';
      notifyListeners();
      return false;
    }

    final existing = await _dbHelper.getCategoryByName(cleanName);
    if (existing != null && existing.id != category.id) {
      _errorMessage = 'Another category named "$cleanName" already exists';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = category.copyWith(
        name: cleanName,
        description: category.description?.trim().isEmpty == true ? null : category.description?.trim(),
        updatedAt: DateTime.now().toIso8601String(),
      );

      await _dbHelper.updateCategory(updated);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update category: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Deletes a category if zero products are assigned to it
  Future<bool> deleteCategory(String id) async {
    final categoryIndex = _categories.indexWhere((c) => c.id == id);
    if (categoryIndex == -1) {
      _errorMessage = 'Category not found';
      notifyListeners();
      return false;
    }

    final targetCategory = _categories[categoryIndex];
    final count = await _dbHelper.getProductCountForCategory(targetCategory.name);

    if (count > 0) {
      _errorMessage =
          'Cannot delete category: $count product(s) are currently assigned to "${targetCategory.name}". Reassign or delete those products first.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.deleteCategory(id);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete category: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // --- Size Management (XS..XXL + Custom) ---

  Future<bool> addSize(String name) async {
    final clean = name.trim().toUpperCase();
    if (clean.isEmpty) {
      _errorMessage = 'Size name is required';
      notifyListeners();
      return false;
    }
    if (_sizes.any((s) => s.name.toUpperCase() == clean)) {
      _errorMessage = 'Size "$clean" already exists';
      notifyListeners();
      return false;
    }

    try {
      final size = FashionSize(
        id: DBHelper.generateId('size'),
        name: clean,
        sortOrder: _sizes.length + 1,
        createdAt: DateTime.now().toIso8601String(),
      );
      await _dbHelper.createSize(size);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add size: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSize(String id) async {
    try {
      await _dbHelper.deleteSize(id);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete size: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // --- Color Management ---

  Future<bool> addColor({required String name, required String hexCode}) async {
    final clean = name.trim();
    if (clean.isEmpty) {
      _errorMessage = 'Color name is required';
      notifyListeners();
      return false;
    }
    if (_colors.any((c) => c.name.toLowerCase() == clean.toLowerCase())) {
      _errorMessage = 'Color "$clean" already exists';
      notifyListeners();
      return false;
    }

    try {
      final color = FashionColor(
        id: DBHelper.generateId('clr'),
        name: clean,
        hexCode: hexCode.startsWith('#') ? hexCode : '#$hexCode',
        createdAt: DateTime.now().toIso8601String(),
      );
      await _dbHelper.createColor(color);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add color: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteColor(String id) async {
    try {
      await _dbHelper.deleteColor(id);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete color: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }
}
