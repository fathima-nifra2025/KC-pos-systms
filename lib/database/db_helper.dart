import 'dart:async';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/category.dart';
import '../models/customer.dart';
import '../models/expense.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/return_record.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../models/stock_movement.dart';
import '../models/store_attributes.dart';
import '../models/supplier.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../utils/db_initializer.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  static Database? _database;
  static int _idSeq = 0;

  DBHelper._internal();

  factory DBHelper() {
    return _instance;
  }

  static String generateId(String prefix) {
    _idSeq = (_idSeq + 1) % 100000;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idSeq';
  }

  /// Get active database instance (initializes if null)
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await initDatabase();
    return _database!;
  }

  /// Initialize database connection
  Future<Database> initDatabase({String? customPath}) async {
    DBInitializer.initEngine();

    final dbPath = customPath ?? await DBInitializer.getDatabaseFilePath();

    _database = await openDatabase(
      dbPath,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await _seedDefaultCategories(db);
        await _seedDefaultSizesAndColors(db);
        await _ensureDefaultSecurityAndAdmin(db);
      },
    );
    return _database!;
  }

  /// Upgrade handler for versions 1 -> 2 -> 3
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final migrationStatements = [
        'ALTER TABLE products ADD COLUMN sku TEXT;',
        'ALTER TABLE products ADD COLUMN gender TEXT;',
        'ALTER TABLE products ADD COLUMN material TEXT;',
        'ALTER TABLE products ADD COLUMN discount REAL DEFAULT 0.0;',
        'ALTER TABLE products ADD COLUMN lowStockThreshold INTEGER DEFAULT 5;',
        'ALTER TABLE products ADD COLUMN isActive INTEGER DEFAULT 1;',
        'ALTER TABLE products ADD COLUMN description TEXT;',
        'ALTER TABLE products ADD COLUMN imagePath TEXT;',
        'ALTER TABLE categories ADD COLUMN isActive INTEGER DEFAULT 1;',
        'ALTER TABLE customers ADD COLUMN notes TEXT;',
        'ALTER TABLE suppliers ADD COLUMN notes TEXT;',
        'ALTER TABLE expenses ADD COLUMN referenceNumber TEXT;',
        'ALTER TABLE expenses ADD COLUMN notes TEXT;',
        'ALTER TABLE sales ADD COLUMN cashierId TEXT;',
        'ALTER TABLE sales ADD COLUMN cashierName TEXT;',
        'ALTER TABLE sales ADD COLUMN notes TEXT;',
        'ALTER TABLE sale_items ADD COLUMN sku TEXT;',
        'ALTER TABLE sale_items ADD COLUMN size TEXT;',
        'ALTER TABLE sale_items ADD COLUMN color TEXT;',
        'ALTER TABLE sale_items ADD COLUMN discount REAL DEFAULT 0.0;',
        'ALTER TABLE returns ADD COLUMN cashierId TEXT;',
      ];

      for (final sql in migrationStatements) {
        try {
          await db.execute(sql);
        } catch (_) {
          // Ignore if column already exists
        }
      }
    }

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sizes (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL UNIQUE,
          sortOrder INTEGER NOT NULL DEFAULT 0,
          isActive INTEGER NOT NULL DEFAULT 1,
          createdAt TEXT NOT NULL
        );
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS colors (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL UNIQUE,
          hexCode TEXT NOT NULL,
          isActive INTEGER NOT NULL DEFAULT 1,
          createdAt TEXT NOT NULL
        );
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS product_variants (
          id TEXT PRIMARY KEY,
          productId TEXT NOT NULL,
          size TEXT NOT NULL,
          color TEXT NOT NULL,
          colorHex TEXT,
          sku TEXT,
          barcode TEXT UNIQUE,
          stockQuantity INTEGER NOT NULL DEFAULT 0,
          priceOverride REAL,
          costOverride REAL,
          lowStockThreshold INTEGER NOT NULL DEFAULT 5,
          isActive INTEGER NOT NULL DEFAULT 1,
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL,
          UNIQUE(productId, size, color),
          FOREIGN KEY (productId) REFERENCES products(id) ON DELETE CASCADE
        );
      ''');

      final v3AlterStatements = [
        'ALTER TABLE sales ADD COLUMN customerName TEXT;',
        'ALTER TABLE sale_items ADD COLUMN variantId TEXT;',
        'ALTER TABLE stock_movements ADD COLUMN variantId TEXT;',
        'ALTER TABLE return_items ADD COLUMN variantId TEXT;',
        'ALTER TABLE return_items ADD COLUMN productName TEXT;',
        'ALTER TABLE return_items ADD COLUMN size TEXT;',
        'ALTER TABLE return_items ADD COLUMN color TEXT;',
        "ALTER TABLE returns ADD COLUMN returnType TEXT DEFAULT 'REFUND';",
        'ALTER TABLE returns ADD COLUMN exchangeSaleId TEXT;',
        'ALTER TABLE returns ADD COLUMN exchangeInvoiceNumber TEXT;',
      ];

      for (final sql in v3AlterStatements) {
        try {
          await db.execute(sql);
        } catch (_) {
          // Ignore if column already exists
        }
      }
    }
  }

  /// Create database tables & seed initial settings & default admin
  Future<void> _onCreate(Database db, int version) async {
    // 1. Users Table
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        passwordHash TEXT NOT NULL,
        fullName TEXT NOT NULL,
        role TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      );
    ''');

    // 2. Categories Table
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      );
    ''');

    // 3. Products Table
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        brand TEXT,
        size TEXT,
        color TEXT,
        price REAL NOT NULL,
        cost REAL NOT NULL,
        stockQuantity INTEGER NOT NULL DEFAULT 0,
        barcode TEXT UNIQUE,
        iconName TEXT,
        supplierId TEXT,
        sku TEXT,
        gender TEXT,
        material TEXT,
        discount REAL DEFAULT 0.0,
        lowStockThreshold INTEGER DEFAULT 5,
        isActive INTEGER NOT NULL DEFAULT 1,
        description TEXT,
        imagePath TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      );
    ''');

    // 4. Sizes Table (XS, S, M, L, XL, XXL + custom)
    await db.execute('''
      CREATE TABLE sizes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        sortOrder INTEGER NOT NULL DEFAULT 0,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL
      );
    ''');

    // 5. Colors Table
    await db.execute('''
      CREATE TABLE colors (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        hexCode TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL
      );
    ''');

    // 6. Product Variants Table (separate stock per product x size x color)
    await db.execute('''
      CREATE TABLE product_variants (
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        size TEXT NOT NULL,
        color TEXT NOT NULL,
        colorHex TEXT,
        sku TEXT,
        barcode TEXT UNIQUE,
        stockQuantity INTEGER NOT NULL DEFAULT 0,
        priceOverride REAL,
        costOverride REAL,
        lowStockThreshold INTEGER NOT NULL DEFAULT 5,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        UNIQUE(productId, size, color),
        FOREIGN KEY (productId) REFERENCES products(id) ON DELETE CASCADE
      );
    ''');

    // 7. Customers Table
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        address TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      );
    ''');

    // 8. Suppliers Table
    await db.execute('''
      CREATE TABLE suppliers (
        id TEXT PRIMARY KEY,
        supplierName TEXT NOT NULL,
        companyName TEXT,
        phone TEXT,
        email TEXT,
        address TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      );
    ''');

    // 9. Sales Table
    await db.execute('''
      CREATE TABLE sales (
        id TEXT PRIMARY KEY,
        invoiceNumber TEXT NOT NULL UNIQUE,
        customerId TEXT,
        customerName TEXT,
        totalAmount REAL NOT NULL,
        taxAmount REAL NOT NULL,
        discountAmount REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        amountTendered REAL NOT NULL,
        changeGiven REAL NOT NULL,
        timestamp TEXT NOT NULL,
        cashierId TEXT,
        cashierName TEXT,
        notes TEXT
      );
    ''');

    // 10. Sale Items Table
    await db.execute('''
      CREATE TABLE sale_items (
        id TEXT PRIMARY KEY,
        saleId TEXT NOT NULL,
        productId TEXT NOT NULL,
        variantId TEXT,
        productName TEXT NOT NULL,
        unitPrice REAL NOT NULL,
        costPrice REAL NOT NULL,
        quantity INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        sku TEXT,
        size TEXT,
        color TEXT,
        discount REAL DEFAULT 0.0,
        FOREIGN KEY (saleId) REFERENCES sales(id) ON DELETE CASCADE
      );
    ''');

    // 11. Stock Movements Table
    await db.execute('''
      CREATE TABLE stock_movements (
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        variantId TEXT,
        movementType TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        referenceId TEXT,
        note TEXT,
        timestamp TEXT NOT NULL
      );
    ''');

    // 12. Expenses Table
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        description TEXT,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        referenceNumber TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL
      );
    ''');

    // 13. Returns Table
    await db.execute('''
      CREATE TABLE returns (
        id TEXT PRIMARY KEY,
        saleId TEXT NOT NULL,
        invoiceNumber TEXT NOT NULL,
        totalRefund REAL NOT NULL,
        reason TEXT,
        returnType TEXT DEFAULT 'REFUND',
        exchangeSaleId TEXT,
        exchangeInvoiceNumber TEXT,
        timestamp TEXT NOT NULL,
        cashierId TEXT
      );
    ''');

    // 14. Return Items Table
    await db.execute('''
      CREATE TABLE return_items (
        id TEXT PRIMARY KEY,
        returnId TEXT NOT NULL,
        productId TEXT NOT NULL,
        variantId TEXT,
        productName TEXT,
        size TEXT,
        color TEXT,
        quantity INTEGER NOT NULL,
        refundAmount REAL NOT NULL,
        FOREIGN KEY (returnId) REFERENCES returns(id) ON DELETE CASCADE
      );
    ''');

    // 15. Settings Table
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    await _seedDefaultSettings(db);
    await _seedDefaultAdminUser(db);
    await _seedDefaultCategories(db);
    await _seedDefaultSizesAndColors(db);
  }

  /// Seed initial fashion categories safely
  Future<void> _seedDefaultCategories(Database db) async {
    final now = DateTime.now().toIso8601String();
    final defaultCategories = [
      {'id': 'cat_dresses', 'name': 'Dresses', 'description': 'Frocks, evening gowns, and casual dresses'},
      {'id': 'cat_shirts', 'name': 'Shirts', 'description': 'Formal and casual button-up shirts'},
      {'id': 'cat_tops', 'name': 'Tops', 'description': 'Blouses, t-shirts, and crop tops'},
      {'id': 'cat_jeans', 'name': 'Jeans', 'description': 'Denim jeans and shorts'},
      {'id': 'cat_outerwear', 'name': 'Outerwear', 'description': 'Jackets, coats, and blazers'},
      {'id': 'cat_accessories', 'name': 'Accessories', 'description': 'Scarves, belts, and fashion items'},
      {'id': 'cat_mens_wear', 'name': "Men's Wear", 'description': "Men's clothing collection"},
      {'id': 'cat_womens_wear', 'name': "Women's Wear", 'description': "Women's clothing collection"},
      {'id': 'cat_kids_wear', 'name': "Kids' Wear", 'description': "Kids and children clothing"},
      {'id': 'cat_tshirts', 'name': 'T-Shirts', 'description': 'Graphic and plain tees'},
      {'id': 'cat_trousers', 'name': 'Trousers', 'description': 'Formal, chinos and casual pants'},
      {'id': 'cat_abayas', 'name': 'Abayas', 'description': 'Traditional and modern abayas'},
      {'id': 'cat_hijabs', 'name': 'Hijabs', 'description': 'Hijabs, scarves and shawls'},
      {'id': 'cat_sarees', 'name': 'Sarees', 'description': 'Traditional sarees and ethnic wear'},
      {'id': 'cat_shalwar', 'name': 'Shalwar', 'description': 'Shalwar kameez and kurtas'},
      {'id': 'cat_skirts', 'name': 'Skirts', 'description': 'Long, midi, and short skirts'},
      {'id': 'cat_jackets', 'name': 'Jackets', 'description': 'Blazers, coats, and winter jackets'},
      {'id': 'cat_sportswear', 'name': 'Sportswear', 'description': 'Gym, activewear and jerseys'},
      {'id': 'cat_underwear', 'name': 'Underwear', 'description': 'Innerwear and loungewear'},
      {'id': 'cat_bags', 'name': 'Bags', 'description': 'Handbags, clutches and backpacks'},
      {'id': 'cat_fashion_acc', 'name': 'Fashion Accessories', 'description': 'Belts, ties, caps, jewelry'},
    ];

    for (final cat in defaultCategories) {
      final nameStr = cat['name'] as String;
      final existing = await db.query(
        'categories',
        where: 'LOWER(name) = ?',
        whereArgs: [nameStr.toLowerCase()],
        limit: 1,
      );

      if (existing.isEmpty) {
        await db.insert(
          'categories',
          {
            'id': cat['id'],
            'name': nameStr,
            'description': cat['description'],
            'isActive': 1,
            'createdAt': now,
            'updatedAt': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  /// Seed standard sizes (XS..XXL) and classic fashion colors safely
  Future<void> _seedDefaultSizesAndColors(Database db) async {
    final now = DateTime.now().toIso8601String();

    for (int i = 0; i < FashionDefaults.standardSizes.length; i++) {
      final sizeName = FashionDefaults.standardSizes[i];
      final existing = await db.query(
        'sizes',
        where: 'UPPER(name) = ?',
        whereArgs: [sizeName.toUpperCase()],
        limit: 1,
      );
      if (existing.isEmpty) {
        await db.insert(
          'sizes',
          {
            'id': 'size_${sizeName.toLowerCase()}',
            'name': sizeName,
            'sortOrder': i + 1,
            'isActive': 1,
            'createdAt': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    for (final c in FashionDefaults.defaultColors) {
      final colorName = c['name']!;
      final existing = await db.query(
        'colors',
        where: 'LOWER(name) = ?',
        whereArgs: [colorName.toLowerCase()],
        limit: 1,
      );
      if (existing.isEmpty) {
        await db.insert(
          'colors',
          {
            'id': c['id']!,
            'name': colorName,
            'hexCode': c['hexCode']!,
            'isActive': 1,
            'createdAt': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  /// Seed initial default application configuration
  Future<void> _seedDefaultSettings(Database db) async {
    final defaultSettings = {
      'storeName': 'KC Store',
      'storeAddress': '123 Fashion Avenue, Colombo, Sri Lanka',
      'storePhone': '+94 11 234 5678',
      'storeEmail': 'info@kcstore.com',
      'currency': 'LKR',
      'taxRate': '0.00',
      'lowStockThreshold': '5',
      'receiptFooter': 'Thank you for shopping with KC Store! Goods once sold can be exchanged within 7 days.',
      'invoicePrefix': 'INV',
      'adminRecoveryPin': AuthService.hashPassword('1234'),
    };

    final batch = db.batch();
    defaultSettings.forEach((key, value) {
      batch.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });
    await batch.commit(noResult: true);
  }

  /// Seed default admin account
  Future<void> _seedDefaultAdminUser(Database db) async {
    final now = DateTime.now().toIso8601String();
    final defaultAdmin = User(
      id: 'usr_admin_default',
      username: 'admin',
      passwordHash: AuthService.hashPassword('Admin@123'),
      fullName: 'Administrator',
      role: 'Administrator',
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert(
      'users',
      defaultAdmin.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Ensures recovery PIN and default admin account exist
  Future<void> _ensureDefaultSecurityAndAdmin(Database db) async {
    final now = DateTime.now().toIso8601String();

    final pinSetting = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['adminRecoveryPin'],
      limit: 1,
    );
    if (pinSetting.isEmpty) {
      await db.insert(
        'settings',
        {
          'key': 'adminRecoveryPin',
          'value': AuthService.hashPassword('1234'),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final adminUser = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: ['admin'],
      limit: 1,
    );

    if (adminUser.isEmpty) {
      await _seedDefaultAdminUser(db);
    } else {
      final currentMap = adminUser.first;
      final currentHash = currentMap['passwordHash'] as String? ?? '';
      final legacyHash = AuthService.hashPassword('ChangeMe123!');

      if (currentHash == legacyHash) {
        await db.update(
          'users',
          {
            'passwordHash': AuthService.hashPassword('Admin@123'),
            'role': 'Administrator',
            'fullName': 'Administrator',
            'isActive': 1,
            'updatedAt': now,
          },
          where: 'username = ?',
          whereArgs: ['admin'],
        );
      }
    }
  }

  // ==========================================
  // --- User Management Database Methods ---
  // ==========================================

  Future<int> createUser(User user) async {
    final db = await database;
    return await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<User?> getUserByUsername(String username) async {
    final db = await database;
    final results = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username.trim()],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return User.fromMap(results.first);
    }
    return null;
  }

  Future<User?> getUserById(String id) async {
    final db = await database;
    final results = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return User.fromMap(results.first);
    }
    return null;
  }

  Future<List<User>> getAllUsers() async {
    final db = await database;
    final results = await db.query('users', orderBy: 'username ASC');
    return results.map((map) => User.fromMap(map)).toList();
  }

  Future<int> updateUser(User user) async {
    final db = await database;
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<int> deactivateUser(String id) async {
    final db = await database;
    return await db.update(
      'users',
      {
        'isActive': 0,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> changeUserPassword(String id, String newPasswordHash) async {
    final db = await database;
    return await db.update(
      'users',
      {
        'passwordHash': newPasswordHash,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // --- Settings Database Methods ---
  // ==========================================

  Future<String?> getSetting(String key) async {
    final db = await database;
    final results = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return results.first['value'] as String?;
    }
    return null;
  }

  Future<int> setSetting(String key, String value) async {
    final db = await database;
    return await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final results = await db.query('settings');
    final map = <String, String>{};
    for (final row in results) {
      map[row['key'] as String] = row['value'] as String;
    }
    return map;
  }

  Future<void> updateSettings(Map<String, String> settings) async {
    final db = await database;
    final batch = db.batch();
    settings.forEach((key, value) {
      batch.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    await batch.commit(noResult: true);
  }

  Future<bool> verifyRecoveryPin(String enteredPin) async {
    final storedHash = await getSetting('adminRecoveryPin');
    if (storedHash == null) {
      final defaultHash = AuthService.hashPassword('1234');
      await setSetting('adminRecoveryPin', defaultHash);
      return AuthService.verifyPassword(enteredPin.trim(), defaultHash);
    }
    return AuthService.verifyPassword(enteredPin.trim(), storedHash);
  }

  Future<int> updateAdminRecoveryPin(String newPin) async {
    final newHash = AuthService.hashPassword(newPin.trim());
    return await setSetting('adminRecoveryPin', newHash);
  }

  Future<bool> resetAdminPassword(String newPassword) async {
    final db = await database;
    final newHash = AuthService.hashPassword(newPassword);
    final count = await db.update(
      'users',
      {
        'passwordHash': newHash,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'username = ?',
      whereArgs: ['admin'],
    );
    return count > 0;
  }

  // ==========================================
  // --- Category, Size & Color Methods ---
  // ==========================================

  Future<int> createCategory(Category category) async {
    final db = await database;
    return await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Category>> getAllCategories() async {
    final db = await database;
    final results = await db.query('categories', orderBy: 'name ASC');
    return results.map((map) => Category.fromMap(map)).toList();
  }

  Future<Category?> getCategoryById(String id) async {
    final db = await database;
    final results = await db.query('categories', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isNotEmpty) return Category.fromMap(results.first);
    return null;
  }

  Future<Category?> getCategoryByName(String name) async {
    final db = await database;
    final results = await db.query(
      'categories',
      where: 'LOWER(name) = ?',
      whereArgs: [name.trim().toLowerCase()],
      limit: 1,
    );
    if (results.isNotEmpty) return Category.fromMap(results.first);
    return null;
  }

  Future<int> updateCategory(Category category) async {
    final db = await database;
    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> deleteCategory(String id) async {
    final db = await database;
    return await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getProductCountForCategory(String categoryName) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM products WHERE LOWER(category) = ?',
      [categoryName.trim().toLowerCase()],
    );
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<Map<String, int>> getAllCategoryProductCounts() async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT category, COUNT(*) as count FROM products GROUP BY category',
    );
    final map = <String, int>{};
    for (final row in results) {
      final cat = row['category'] as String?;
      final count = (row['count'] as num? ?? 0).toInt();
      if (cat != null) {
        map[cat.toLowerCase()] = count;
      }
    }
    return map;
  }

  Future<List<FashionSize>> getAllSizes() async {
    final db = await database;
    final results = await db.query('sizes', orderBy: 'sortOrder ASC, name ASC');
    return results.map((map) => FashionSize.fromMap(map)).toList();
  }

  Future<int> createSize(FashionSize size) async {
    final db = await database;
    return await db.insert('sizes', size.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<int> deleteSize(String id) async {
    final db = await database;
    return await db.delete('sizes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<FashionColor>> getAllColors() async {
    final db = await database;
    final results = await db.query('colors', orderBy: 'name ASC');
    return results.map((map) => FashionColor.fromMap(map)).toList();
  }

  Future<int> createColor(FashionColor color) async {
    final db = await database;
    return await db.insert('colors', color.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<int> updateColor(FashionColor color) async {
    final db = await database;
    return await db.update('colors', color.toMap(), where: 'id = ?', whereArgs: [color.id]);
  }

  Future<int> deleteColor(String id) async {
    final db = await database;
    return await db.delete('colors', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // --- Product & Variant Database Methods ---
  // ==========================================

  Future<int> createProduct(Product product) async {
    final db = await database;
    return await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> saveProductWithVariants(Product product, List<ProductVariant> variants) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final totalStock = variants.isNotEmpty
          ? variants.fold<int>(0, (sum, v) => sum + v.stockQuantity)
          : product.stockQuantity;
      final sizeSummary = variants.isNotEmpty
          ? variants.map((v) => v.size).toSet().join(', ')
          : product.size;
      final colorSummary = variants.isNotEmpty
          ? variants.map((v) => v.color).toSet().join(', ')
          : product.color;

      final prodToInsert = product.copyWith(
        stockQuantity: totalStock,
        size: sizeSummary,
        color: colorSummary,
        updatedAt: now,
      );

      await txn.insert(
        'products',
        prodToInsert.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      for (final v in variants) {
        await txn.insert(
          'product_variants',
          v.copyWith(productId: product.id, updatedAt: now).toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
    });
  }

  Future<void> updateProductWithVariants(Product product, List<ProductVariant> variants) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final totalStock = variants.isNotEmpty
          ? variants.fold<int>(0, (sum, v) => sum + v.stockQuantity)
          : product.stockQuantity;
      final sizeSummary = variants.isNotEmpty
          ? variants.map((v) => v.size).toSet().join(', ')
          : product.size;
      final colorSummary = variants.isNotEmpty
          ? variants.map((v) => v.color).toSet().join(', ')
          : product.color;

      final prodToUpdate = product.copyWith(
        stockQuantity: totalStock,
        size: sizeSummary,
        color: colorSummary,
        updatedAt: now,
      );

      await txn.update(
        'products',
        prodToUpdate.toMap(),
        where: 'id = ?',
        whereArgs: [product.id],
      );

      await txn.delete(
        'product_variants',
        where: 'productId = ?',
        whereArgs: [product.id],
      );

      for (final v in variants) {
        await txn.insert(
          'product_variants',
          v.copyWith(productId: product.id, updatedAt: now).toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
    });
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final results = await db.query('products', orderBy: 'name ASC');
    final variantRows = await db.query('product_variants', orderBy: 'size ASC, color ASC');

    final variantsByProduct = <String, List<ProductVariant>>{};
    for (final row in variantRows) {
      final v = ProductVariant.fromMap(row);
      variantsByProduct.putIfAbsent(v.productId, () => []).add(v);
    }

    return results.map((map) {
      final id = map['id'] as String;
      return Product.fromMap(map, variants: variantsByProduct[id] ?? const []);
    }).toList();
  }

  Future<Product?> getProductById(String id) async {
    final db = await database;
    final results = await db.query('products', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isEmpty) return null;
    final variantRows = await db.query(
      'product_variants',
      where: 'productId = ?',
      whereArgs: [id],
      orderBy: 'size ASC, color ASC',
    );
    final variants = variantRows.map((v) => ProductVariant.fromMap(v)).toList();
    return Product.fromMap(results.first, variants: variants);
  }

  Future<List<ProductVariant>> getVariantsForProduct(String productId) async {
    final db = await database;
    final rows = await db.query(
      'product_variants',
      where: 'productId = ?',
      whereArgs: [productId],
      orderBy: 'size ASC, color ASC',
    );
    return rows.map((r) => ProductVariant.fromMap(r)).toList();
  }

  Future<ProductVariant?> getVariantByBarcodeOrSku(String code) async {
    final db = await database;
    final trimmed = code.trim();
    final rows = await db.query(
      'product_variants',
      where: 'LOWER(barcode) = ? OR LOWER(sku) = ?',
      whereArgs: [trimmed.toLowerCase(), trimmed.toLowerCase()],
      limit: 1,
    );
    if (rows.isNotEmpty) return ProductVariant.fromMap(rows.first);
    return null;
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final trimmed = barcode.trim();
    final results = await db.query(
      'products',
      where: 'LOWER(barcode) = ? OR LOWER(sku) = ?',
      whereArgs: [trimmed.toLowerCase(), trimmed.toLowerCase()],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return getProductById(results.first['id'] as String);
    }

    // Fallback: look up matching variant barcode/sku
    final variant = await getVariantByBarcodeOrSku(trimmed);
    if (variant != null) {
      return getProductById(variant.productId);
    }
    return null;
  }

  Future<Product?> getProductBySku(String sku) async {
    final db = await database;
    final results = await db.query(
      'products',
      where: 'LOWER(sku) = ?',
      whereArgs: [sku.trim().toLowerCase()],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return getProductById(results.first['id'] as String);
    }
    return null;
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(String id) async {
    final db = await database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // --- Inventory & Stock Movements ---
  // ==========================================

  Future<void> adjustProductStock({
    required String productId,
    String? variantId,
    required int newStockQuantity,
    required String movementType,
    required int quantityDelta,
    String? note,
    String? referenceId,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      if (variantId != null) {
        await txn.update(
          'product_variants',
          {
            'stockQuantity': newStockQuantity,
            'updatedAt': now,
          },
          where: 'id = ?',
          whereArgs: [variantId],
        );

        final sumResult = await txn.rawQuery(
          'SELECT COALESCE(SUM(stockQuantity), 0) as total FROM product_variants WHERE productId = ?',
          [productId],
        );
        final parentStock = (sumResult.first['total'] as num? ?? 0).toInt();

        await txn.update(
          'products',
          {
            'stockQuantity': parentStock,
            'updatedAt': now,
          },
          where: 'id = ?',
          whereArgs: [productId],
        );
      } else {
        await txn.update(
          'products',
          {
            'stockQuantity': newStockQuantity,
            'updatedAt': now,
          },
          where: 'id = ?',
          whereArgs: [productId],
        );
      }

      await txn.insert('stock_movements', {
        'id': generateId('mov'),
        'productId': productId,
        'variantId': variantId,
        'movementType': movementType,
        'quantity': quantityDelta,
        'referenceId': referenceId,
        'note': note,
        'timestamp': now,
      });
    });
  }

  Future<List<StockMovement>> getStockMovementsForProduct(String productId) async {
    final db = await database;
    final results = await db.query(
      'stock_movements',
      where: 'productId = ?',
      whereArgs: [productId],
      orderBy: 'timestamp DESC',
    );
    return results.map((map) => StockMovement.fromMap(map)).toList();
  }

  Future<List<StockMovement>> getAllStockMovements({int limit = 100}) async {
    final db = await database;
    final results = await db.query(
      'stock_movements',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return results.map((map) => StockMovement.fromMap(map)).toList();
  }

  Future<List<Map<String, dynamic>>> getLowStockAlerts({int defaultThreshold = 5}) async {
    final products = await getAllProducts();
    final alerts = <Map<String, dynamic>>[];

    for (final p in products) {
      if (!p.isActive) continue;
      if (p.variants.isNotEmpty) {
        for (final v in p.variants) {
          if (!v.isActive) continue;
          final thresh = v.lowStockThreshold > 0 ? v.lowStockThreshold : defaultThreshold;
          if (v.stockQuantity <= thresh) {
            alerts.add({
              'product': p,
              'variant': v,
              'stockQuantity': v.stockQuantity,
              'threshold': thresh,
              'label': '${p.name} (${v.size} • ${v.color})',
            });
          }
        }
      } else {
        final thresh = p.lowStockThreshold > 0 ? p.lowStockThreshold : defaultThreshold;
        if (p.stockQuantity <= thresh) {
          alerts.add({
            'product': p,
            'variant': null,
            'stockQuantity': p.stockQuantity,
            'threshold': thresh,
            'label': p.name,
          });
        }
      }
    }

    alerts.sort((a, b) => (a['stockQuantity'] as int).compareTo(b['stockQuantity'] as int));
    return alerts;
  }

  // ==========================================
  // --- Customer Database Methods ---
  // ==========================================

  Future<int> createCustomer(Customer customer) async {
    final db = await database;
    return await db.insert(
      'customers',
      customer.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final results = await db.query('customers', orderBy: 'name ASC');
    return results.map((map) => Customer.fromMap(map)).toList();
  }

  Future<Customer?> getCustomerById(String id) async {
    final db = await database;
    final results = await db.query('customers', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isNotEmpty) return Customer.fromMap(results.first);
    return null;
  }

  Future<List<Customer>> searchCustomers(String query) async {
    final db = await database;
    final q = '%${query.trim()}%';
    final results = await db.query(
      'customers',
      where: 'name LIKE ? OR phone LIKE ? OR email LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'name ASC',
    );
    return results.map((map) => Customer.fromMap(map)).toList();
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await database;
    return await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  Future<int> deleteCustomer(String id) async {
    final db = await database;
    return await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Sale>> getCustomerPurchaseHistory(String customerId) async {
    final db = await database;
    final results = await db.query(
      'sales',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'timestamp DESC',
    );
    final sales = <Sale>[];
    for (final row in results) {
      final saleId = row['id'] as String;
      final itemRows = await db.query('sale_items', where: 'saleId = ?', whereArgs: [saleId]);
      final items = itemRows.map((i) => SaleItem.fromMap(i)).toList();
      sales.add(Sale.fromMap(row, items: items));
    }
    return sales;
  }

  // ==========================================
  // --- Supplier Database Methods ---
  // ==========================================

  Future<int> createSupplier(Supplier supplier) async {
    final db = await database;
    return await db.insert(
      'suppliers',
      supplier.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Supplier>> getAllSuppliers() async {
    final db = await database;
    final results = await db.query('suppliers', orderBy: 'supplierName ASC');
    return results.map((map) => Supplier.fromMap(map)).toList();
  }

  Future<Supplier?> getSupplierById(String id) async {
    final db = await database;
    final results = await db.query('suppliers', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isNotEmpty) return Supplier.fromMap(results.first);
    return null;
  }

  Future<List<Supplier>> searchSuppliers(String query) async {
    final db = await database;
    final q = '%${query.trim()}%';
    final results = await db.query(
      'suppliers',
      where: 'supplierName LIKE ? OR companyName LIKE ? OR phone LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'supplierName ASC',
    );
    return results.map((map) => Supplier.fromMap(map)).toList();
  }

  Future<int> updateSupplier(Supplier supplier) async {
    final db = await database;
    return await db.update(
      'suppliers',
      supplier.toMap(),
      where: 'id = ?',
      whereArgs: [supplier.id],
    );
  }

  Future<int> deleteSupplier(String id) async {
    final db = await database;
    return await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // --- Expense Database Methods ---
  // ==========================================

  Future<int> createExpense(Expense expense) async {
    final db = await database;
    return await db.insert(
      'expenses',
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final results = await db.query('expenses', orderBy: 'date DESC, createdAt DESC');
    return results.map((map) => Expense.fromMap(map)).toList();
  }

  Future<List<Expense>> getExpensesByDateRange(String startDate, String endDate) async {
    final db = await database;
    final results = await db.query(
      'expenses',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date DESC',
    );
    return results.map((map) => Expense.fromMap(map)).toList();
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(String id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTodayExpensesTotal() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final results = await db.rawQuery(
      'SELECT SUM(amount) as total FROM expenses WHERE date = ?',
      [today],
    );
    if (results.isNotEmpty && results.first['total'] != null) {
      return (results.first['total'] as num).toDouble();
    }
    return 0.0;
  }

  // ==========================================
  // --- Sales & POS Database Methods ---
  // ==========================================

  Future<String> generateInvoiceNumber({String? prefixOverride}) async {
    final prefix = prefixOverride ?? (await getSetting('invoicePrefix')) ?? 'INV';
    final now = DateTime.now();
    final dateStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final db = await database;
    final countResult = await db.rawQuery(
      "SELECT COUNT(*) as cnt FROM sales WHERE invoiceNumber LIKE ?",
      ['$prefix-$dateStr-%'],
    );
    var seq = (countResult.first['cnt'] as num? ?? 0).toInt() + 1;
    while (true) {
      final candidate = '$prefix-$dateStr-${seq.toString().padLeft(4, '0')}';
      final exists = await db.query(
        'sales',
        columns: ['id'],
        where: 'invoiceNumber = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (exists.isEmpty) return candidate;
      seq++;
    }
  }

  Future<void> _deductSaleItemInTxn(Transaction txn, SaleItem item, String invoiceNumber, String now) async {
    if (item.variantId != null) {
      final varRows = await txn.query(
        'product_variants',
        columns: ['stockQuantity', 'size', 'color'],
        where: 'id = ?',
        whereArgs: [item.variantId],
        limit: 1,
      );
      if (varRows.isEmpty) {
        throw Exception('Variant not found for ${item.productName}');
      }
      final currentStock = (varRows.first['stockQuantity'] as num).toInt();
      if (currentStock < item.quantity) {
        throw Exception('Insufficient stock for ${item.productName} (${item.size ?? ""} ${item.color ?? ""})');
      }
      final newStock = currentStock - item.quantity;
      await txn.update(
        'product_variants',
        {'stockQuantity': newStock, 'updatedAt': now},
        where: 'id = ?',
        whereArgs: [item.variantId],
      );

      final sumResult = await txn.rawQuery(
        'SELECT COALESCE(SUM(stockQuantity), 0) as total FROM product_variants WHERE productId = ?',
        [item.productId],
      );
      final totalParentStock = (sumResult.first['total'] as num? ?? 0).toInt();
      await txn.update(
        'products',
        {'stockQuantity': totalParentStock, 'updatedAt': now},
        where: 'id = ?',
        whereArgs: [item.productId],
      );

      await txn.insert('stock_movements', {
        'id': generateId('mov'),
        'productId': item.productId,
        'variantId': item.variantId,
        'movementType': 'SALE',
        'quantity': -item.quantity,
        'referenceId': invoiceNumber,
        'note': 'POS Sale: $invoiceNumber (${item.size ?? ''} ${item.color ?? ''})'.trim(),
        'timestamp': now,
      });
    } else {
      final prodRows = await txn.query(
        'products',
        columns: ['stockQuantity'],
        where: 'id = ?',
        whereArgs: [item.productId],
        limit: 1,
      );

      if (prodRows.isNotEmpty) {
        final currentStock = (prodRows.first['stockQuantity'] as num).toInt();
        if (currentStock < item.quantity) {
          throw Exception('Insufficient stock for ${item.productName}');
        }
        final newStock = currentStock - item.quantity;
        await txn.update(
          'products',
          {'stockQuantity': newStock, 'updatedAt': now},
          where: 'id = ?',
          whereArgs: [item.productId],
        );

        await txn.insert('stock_movements', {
          'id': generateId('mov'),
          'productId': item.productId,
          'variantId': null,
          'movementType': 'SALE',
          'quantity': -item.quantity,
          'referenceId': invoiceNumber,
          'note': 'POS Sale: $invoiceNumber',
          'timestamp': now,
        });
      }
    }
  }

  Future<void> createSaleWithItems({
    required Sale sale,
    required List<SaleItem> items,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.insert('sales', sale.toMap());
      for (final item in items) {
        await txn.insert('sale_items', item.toMap());
        await _deductSaleItemInTxn(txn, item, sale.invoiceNumber, now);
      }
    });
  }

  Future<List<Sale>> getAllSales({int? limit, int? offset}) async {
    final db = await database;
    final results = await db.query(
      'sales',
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );

    final sales = <Sale>[];
    for (final row in results) {
      final saleId = row['id'] as String;
      final itemRows = await db.query('sale_items', where: 'saleId = ?', whereArgs: [saleId]);
      final items = itemRows.map((i) => SaleItem.fromMap(i)).toList();
      sales.add(Sale.fromMap(row, items: items));
    }
    return sales;
  }

  Future<Sale?> getSaleById(String id) async {
    final db = await database;
    final results = await db.query('sales', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isEmpty) return null;

    final itemRows = await db.query('sale_items', where: 'saleId = ?', whereArgs: [id]);
    final items = itemRows.map((i) => SaleItem.fromMap(i)).toList();
    return Sale.fromMap(results.first, items: items);
  }

  Future<Sale?> getSaleByInvoiceNumber(String invoiceNumber) async {
    final db = await database;
    final results = await db.query(
      'sales',
      where: 'LOWER(invoiceNumber) = ?',
      whereArgs: [invoiceNumber.trim().toLowerCase()],
      limit: 1,
    );
    if (results.isEmpty) return null;

    final saleId = results.first['id'] as String;
    final itemRows = await db.query('sale_items', where: 'saleId = ?', whereArgs: [saleId]);
    final items = itemRows.map((i) => SaleItem.fromMap(i)).toList();
    return Sale.fromMap(results.first, items: items);
  }

  Future<List<SaleItem>> getSaleItems(String saleId) async {
    final db = await database;
    final results = await db.query('sale_items', where: 'saleId = ?', whereArgs: [saleId]);
    return results.map((i) => SaleItem.fromMap(i)).toList();
  }

  Future<List<Sale>> getSalesByDateRange(String startDate, String endDate) async {
    final db = await database;
    final results = await db.query(
      'sales',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'timestamp DESC',
    );

    final sales = <Sale>[];
    for (final row in results) {
      final saleId = row['id'] as String;
      final itemRows = await db.query('sale_items', where: 'saleId = ?', whereArgs: [saleId]);
      final items = itemRows.map((i) => SaleItem.fromMap(i)).toList();
      sales.add(Sale.fromMap(row, items: items));
    }
    return sales;
  }

  // ==========================================
  // --- Returns & Exchanges Database Methods ---
  // ==========================================

  Future<void> _restoreReturnItemInTxn(
    Transaction txn,
    ReturnItem item,
    String referenceInvoice,
    String reasonNote,
    String now,
  ) async {
    if (item.variantId != null) {
      final varRows = await txn.query(
        'product_variants',
        columns: ['stockQuantity'],
        where: 'id = ?',
        whereArgs: [item.variantId],
        limit: 1,
      );
      if (varRows.isNotEmpty) {
        final currentStock = (varRows.first['stockQuantity'] as num).toInt();
        final newStock = currentStock + item.quantity;
        await txn.update(
          'product_variants',
          {'stockQuantity': newStock, 'updatedAt': now},
          where: 'id = ?',
          whereArgs: [item.variantId],
        );
        final sumResult = await txn.rawQuery(
          'SELECT COALESCE(SUM(stockQuantity), 0) as total FROM product_variants WHERE productId = ?',
          [item.productId],
        );
        final parentStock = (sumResult.first['total'] as num? ?? 0).toInt();
        await txn.update(
          'products',
          {'stockQuantity': parentStock, 'updatedAt': now},
          where: 'id = ?',
          whereArgs: [item.productId],
        );
      }
    } else {
      final prodRows = await txn.query(
        'products',
        columns: ['stockQuantity'],
        where: 'id = ?',
        whereArgs: [item.productId],
        limit: 1,
      );
      if (prodRows.isNotEmpty) {
        final currentStock = (prodRows.first['stockQuantity'] as num).toInt();
        final newStock = currentStock + item.quantity;
        await txn.update(
          'products',
          {'stockQuantity': newStock, 'updatedAt': now},
          where: 'id = ?',
          whereArgs: [item.productId],
        );
      }
    }

    await txn.insert('stock_movements', {
      'id': generateId('mov'),
      'productId': item.productId,
      'variantId': item.variantId,
      'movementType': 'RETURN',
      'quantity': item.quantity,
      'referenceId': referenceInvoice,
      'note': reasonNote,
      'timestamp': now,
    });
  }

  Future<void> createReturnWithItems({
    required ReturnRecord returnRecord,
    required List<ReturnItem> items,
    Sale? exchangeSale,
    List<SaleItem> exchangeItems = const [],
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.insert('returns', returnRecord.toMap());

      for (final item in items) {
        await txn.insert('return_items', item.toMap());
        await _restoreReturnItemInTxn(
          txn,
          item,
          returnRecord.invoiceNumber,
          'Customer ${returnRecord.returnType}: ${returnRecord.reason ?? "Exchange/Refund"}',
          now,
        );
      }

      if (exchangeSale != null && exchangeItems.isNotEmpty) {
        await txn.insert('sales', exchangeSale.toMap());
        for (final exItem in exchangeItems) {
          await txn.insert('sale_items', exItem.toMap());
          await _deductSaleItemInTxn(txn, exItem, exchangeSale.invoiceNumber, now);
        }
      }
    });
  }

  Future<List<ReturnRecord>> getAllReturns() async {
    final db = await database;
    final results = await db.query('returns', orderBy: 'timestamp DESC');
    final returns = <ReturnRecord>[];
    for (final row in results) {
      final returnId = row['id'] as String;
      final itemRows = await db.query('return_items', where: 'returnId = ?', whereArgs: [returnId]);
      final items = itemRows.map((i) => ReturnItem.fromMap(i)).toList();
      returns.add(ReturnRecord.fromMap(row, items: items));
    }
    return returns;
  }

  Future<ReturnRecord?> getReturnById(String id) async {
    final db = await database;
    final results = await db.query('returns', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isEmpty) return null;

    final itemRows = await db.query('return_items', where: 'returnId = ?', whereArgs: [id]);
    final items = itemRows.map((i) => ReturnItem.fromMap(i)).toList();
    return ReturnRecord.fromMap(results.first, items: items);
  }

  // ==========================================
  // --- Dashboard & Report Aggregations ---
  // ==========================================

  Future<double> getTodayRevenue() async {
    final db = await database;
    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      "SELECT SUM(totalAmount) as total FROM sales WHERE timestamp LIKE ?",
      ['$todayPrefix%'],
    );
    if (result.isNotEmpty && result.first['total'] != null) {
      return (result.first['total'] as num).toDouble();
    }
    return 0.0;
  }

  Future<int> getTodayTransactionCount() async {
    final db = await database;
    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM sales WHERE timestamp LIKE ?",
      ['$todayPrefix%'],
    );
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<int> getTotalProductsCount() async {
    final db = await database;
    final result = await db.rawQuery("SELECT COUNT(*) as count FROM products");
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<int> getLowStockCount({int threshold = 5}) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM products WHERE stockQuantity <= ? AND stockQuantity > 0",
      [threshold],
    );
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<int> getOutOfStockCount() async {
    final db = await database;
    final result = await db.rawQuery("SELECT COUNT(*) as count FROM products WHERE stockQuantity <= 0");
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<int> getTotalCustomersCount() async {
    final db = await database;
    final result = await db.rawQuery("SELECT COUNT(*) as count FROM customers");
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<int> getTotalSuppliersCount() async {
    final db = await database;
    final result = await db.rawQuery("SELECT COUNT(*) as count FROM suppliers");
    if (result.isNotEmpty && result.first['count'] != null) {
      return (result.first['count'] as num).toInt();
    }
    return 0;
  }

  Future<double> getTodayGrossProfit() async {
    final db = await database;
    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery('''
      SELECT SUM((si.unitPrice - si.costPrice) * si.quantity) as grossProfit
      FROM sale_items si
      JOIN sales s ON si.saleId = s.id
      WHERE s.timestamp LIKE ?
    ''', ['$todayPrefix%']);
    if (result.isNotEmpty && result.first['grossProfit'] != null) {
      return (result.first['grossProfit'] as num).toDouble();
    }
    return 0.0;
  }

  Future<double> getTodayNetProfit() async {
    final gross = await getTodayGrossProfit();
    final expenses = await getTodayExpensesTotal();
    return gross - expenses;
  }

  Future<List<Map<String, dynamic>>> getTopSellingProducts({int limit = 5}) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT 
        si.productId, 
        si.productName,
        MAX(p.imagePath) as imagePath,
        MAX(p.category) as category,
        SUM(si.quantity) as totalSold, 
        SUM(si.subtotal) as totalRevenue,
        SUM((si.unitPrice - si.costPrice) * si.quantity) as totalProfit
      FROM sale_items si
      LEFT JOIN products p ON si.productId = p.id
      GROUP BY si.productId, si.productName
      ORDER BY totalSold DESC
      LIMIT ?
    ''', [limit]);
  }

  Future<List<Map<String, dynamic>>> getSalesByCategoryAndDepartment({
    required String startIso,
    required String endIso,
  }) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT
        COALESCE(p.gender, 'Unisex') as department,
        COALESCE(p.category, 'General') as category,
        SUM(si.quantity) as unitsSold,
        SUM(si.subtotal) as revenue,
        SUM((si.unitPrice - si.costPrice) * si.quantity) as profit
      FROM sale_items si
      JOIN sales s ON si.saleId = s.id
      LEFT JOIN products p ON si.productId = p.id
      WHERE s.timestamp >= ? AND s.timestamp <= ?
      GROUP BY COALESCE(p.gender, 'Unisex'), COALESCE(p.category, 'General')
      ORDER BY revenue DESC
    ''', [startIso, endIso]);
  }

  Future<List<Map<String, dynamic>>> getRecentSales({int limit = 5}) async {
    final db = await database;
    return await db.query(
      'sales',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
  }

  // ==========================================
  // --- Demo Fashion Catalog Seeder ---
  // ==========================================

  Future<void> seedFashionDemoCatalog() async {
    final now = DateTime.now().toIso8601String();
    final db = await database;

    final demoSuppliers = [
      Supplier(id: 'supp_colombo_tex', supplierName: 'Colombo Textile Mills', companyName: 'CTM Garments', phone: '+94 11 254 1122', email: 'sales@ctm.lk', address: 'Biyagama FTZ', createdAt: now, updatedAt: now),
      Supplier(id: 'supp_lanka_silk', supplierName: 'Lanka Silk & Cotton', companyName: 'Lanka Silk Ltd', phone: '+94 81 223 3445', email: 'orders@lankasilk.lk', address: 'Kandy Industrial Park', createdAt: now, updatedAt: now),
      Supplier(id: 'supp_urban_stitch', supplierName: 'Urban Stitch Denim', companyName: 'Urban Stitch Inc', phone: '+94 77 445 6677', email: 'denim@urbanstitch.lk', address: 'Katunayake EPZ', createdAt: now, updatedAt: now),
    ];
    for (final s in demoSuppliers) {
      await db.insert('suppliers', s.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    final demoCustomers = [
      Customer(id: 'cust_sandun', name: 'Sandun Jayasuriya', phone: '+94 77 123 4567', email: 'sandun@gmail.com', address: 'Colombo 05', notes: 'VIP Loyalty Member', createdAt: now, updatedAt: now),
      Customer(id: 'cust_fatima', name: 'Fatima Nifra', phone: '+94 71 889 9001', email: 'fatima@yahoo.com', address: 'Kandy Road, Kadawatha', notes: 'Prefers modest collection', createdAt: now, updatedAt: now),
      Customer(id: 'cust_priya', name: 'Priyanka Senanayake', phone: '+94 76 332 2114', email: 'priya@outlook.com', address: 'Mount Lavinia', createdAt: now, updatedAt: now),
    ];
    for (final c in demoCustomers) {
      await db.insert('customers', c.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    final demoEntries = <Map<String, dynamic>>[
      {
        'product': Product(
          id: 'prod_linen_shirt_white',
          name: 'Pure Linen Tailored Shirt',
          category: 'Shirts',
          brand: 'KC Menswear',
          price: 4200.0,
          cost: 2300.0,
          stockQuantity: 28,
          sku: 'SHT-M001',
          barcode: '89010010001',
          gender: 'Men',
          material: '100% Pure Linen',
          supplierId: 'supp_colombo_tex',
          imagePath: 'asset:assets/images/products/shirt_linen.jpg',
          description: 'Breathable summer linen formal and casual shirt.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'S', 'color': 'White', 'hex': '#F8FAFC', 'stock': 6, 'barcode': '890100100011'},
          {'size': 'M', 'color': 'White', 'hex': '#F8FAFC', 'stock': 9, 'barcode': '890100100012'},
          {'size': 'L', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 8, 'barcode': '890100100013'},
          {'size': 'XL', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 5, 'barcode': '890100100014'},
        ],
      },
      {
        'product': Product(
          id: 'prod_floral_maxi',
          name: 'Floral Summer Maxi Dress',
          category: 'Dresses',
          brand: 'KC Elegance',
          price: 5400.0,
          cost: 3000.0,
          stockQuantity: 22,
          sku: 'DRS-W002',
          barcode: '89010010002',
          gender: 'Women',
          material: 'Silk Chiffon',
          supplierId: 'supp_lanka_silk',
          imagePath: 'asset:assets/images/products/dress_floral.jpg',
          description: 'Flowing floral maxi dress with waist tie.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'XS', 'color': 'Peach', 'hex': '#FDBA74', 'stock': 4, 'barcode': '890100100021'},
          {'size': 'S', 'color': 'Peach', 'hex': '#FDBA74', 'stock': 7, 'barcode': '890100100022'},
          {'size': 'M', 'color': 'Dusty Rose', 'hex': '#D4A5A5', 'stock': 8, 'barcode': '890100100023'},
          {'size': 'L', 'color': 'Dusty Rose', 'hex': '#D4A5A5', 'stock': 3, 'barcode': '890100100024'},
        ],
      },
      {
        'product': Product(
          id: 'prod_denim_jeans_blue',
          name: 'Slim Stretch Indigo Jeans',
          category: 'Jeans',
          brand: 'Urban Stitch',
          price: 5200.0,
          cost: 3100.0,
          stockQuantity: 24,
          sku: 'JNS-M003',
          barcode: '89010010003',
          gender: 'Men',
          material: 'Stretch Denim',
          supplierId: 'supp_urban_stitch',
          imagePath: 'asset:assets/images/products/jeans_indigo.jpg',
          description: 'Comfort-stretch tapered indigo denim.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'S', 'color': 'Indigo Denim', 'hex': '#312E81', 'stock': 5, 'barcode': '890100100031'},
          {'size': 'M', 'color': 'Indigo Denim', 'hex': '#312E81', 'stock': 9, 'barcode': '890100100032'},
          {'size': 'L', 'color': 'Black', 'hex': '#111827', 'stock': 6, 'barcode': '890100100033'},
          {'size': 'XL', 'color': 'Black', 'hex': '#111827', 'stock': 4, 'barcode': '890100100034'},
        ],
      },
      {
        'product': Product(
          id: 'prod_kids_party_frock',
          name: 'Girls Tulle Princess Frock',
          category: "Kids' Wear",
          brand: 'Little KC',
          price: 3600.0,
          cost: 1950.0,
          stockQuantity: 19,
          sku: 'KID-G004',
          barcode: '89010010004',
          gender: 'Kids',
          material: 'Tulle & Soft Satin',
          supplierId: 'supp_lanka_silk',
          imagePath: 'asset:assets/images/products/kids_frock.jpg',
          description: 'Layered tulle kids party dress with satin bow.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'XS', 'color': 'Sky Blue', 'hex': '#38BDF8', 'stock': 7, 'barcode': '890100100041'},
          {'size': 'S', 'color': 'Sky Blue', 'hex': '#38BDF8', 'stock': 7, 'barcode': '890100100042'},
          {'size': 'M', 'color': 'Dusty Rose', 'hex': '#D4A5A5', 'stock': 5, 'barcode': '890100100043'},
        ],
      },
      {
        'product': Product(
          id: 'prod_black_abaya',
          name: 'Premium Dubai Crepe Abaya',
          category: 'Abayas',
          brand: 'KC Modest',
          price: 7800.0,
          cost: 4500.0,
          stockQuantity: 16,
          sku: 'ABY-W005',
          barcode: '89010010005',
          gender: 'Women',
          material: 'Nidha Crepe',
          supplierId: 'supp_lanka_silk',
          imagePath: 'asset:assets/images/products/abaya_black.jpg',
          description: 'Signature modest abaya with matching sheila.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'S', 'color': 'Black', 'hex': '#111827', 'stock': 4, 'barcode': '890100100051'},
          {'size': 'M', 'color': 'Black', 'hex': '#111827', 'stock': 6, 'barcode': '890100100052'},
          {'size': 'L', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 4, 'barcode': '890100100053'},
          {'size': 'XL', 'color': 'Maroon', 'hex': '#7F1D1D', 'stock': 2, 'barcode': '890100100054'},
        ],
      },
      {
        'product': Product(
          id: 'prod_blazer_navy',
          name: 'Tailored Two-Button Blazer',
          category: 'Jackets',
          brand: 'KC Sartorial',
          price: 11500.0,
          cost: 6800.0,
          stockQuantity: 11,
          sku: 'BLZ-M006',
          barcode: '89010010006',
          gender: 'Men',
          material: 'Poly-Wool Blend',
          supplierId: 'supp_colombo_tex',
          imagePath: 'asset:assets/images/products/jacket_blazer.jpg',
          description: 'Structured blazer for business and formal occasions.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'M', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 4, 'barcode': '890100100061'},
          {'size': 'L', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 4, 'barcode': '890100100062'},
          {'size': 'XL', 'color': 'Charcoal', 'hex': '#374151', 'stock': 3, 'barcode': '890100100063'},
        ],
      },
      {
        'product': Product(
          id: 'prod_cotton_kurta',
          name: 'Embroidered Cotton Kurta Top',
          category: 'Tops',
          brand: 'KC Ethnic',
          price: 3400.0,
          cost: 1850.0,
          stockQuantity: 20,
          sku: 'TOP-W007',
          barcode: '89010010007',
          gender: 'Women',
          material: 'Handloom Cotton',
          supplierId: 'supp_lanka_silk',
          imagePath: 'asset:assets/images/products/top_kurta.jpg',
          description: 'Artisan embroidered tunic kurta top.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'S', 'color': 'Emerald Green', 'hex': '#065F46', 'stock': 6, 'barcode': '890100100071'},
          {'size': 'M', 'color': 'Emerald Green', 'hex': '#065F46', 'stock': 8, 'barcode': '890100100072'},
          {'size': 'L', 'color': 'Maroon', 'hex': '#7F1D1D', 'stock': 6, 'barcode': '890100100073'},
        ],
      },
      {
        'product': Product(
          id: 'prod_mens_chinos',
          name: 'Tapered Casual Chino Trousers',
          category: 'Trousers',
          brand: 'KC Menswear',
          price: 4400.0,
          cost: 2450.0,
          stockQuantity: 17,
          sku: 'TRS-M008',
          barcode: '89010010008',
          gender: 'Men',
          material: 'Cotton Twill',
          supplierId: 'supp_urban_stitch',
          imagePath: 'asset:assets/images/products/trousers_chino.jpg',
          description: 'Smart-casual chino pants with stretch waistband.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'M', 'color': 'Beige', 'hex': '#D6C7B2', 'stock': 7, 'barcode': '890100100081'},
          {'size': 'L', 'color': 'Beige', 'hex': '#D6C7B2', 'stock': 6, 'barcode': '890100100082'},
          {'size': 'XL', 'color': 'Olive', 'hex': '#4D7C0F', 'stock': 4, 'barcode': '890100100083'},
        ],
      },
      {
        'product': Product(
          id: 'prod_cotton_graphic_tee',
          name: 'Vintage Washed Crewneck Tee',
          category: 'T-Shirts',
          brand: 'KC Streetwear',
          price: 2400.0,
          cost: 1200.0,
          stockQuantity: 32,
          sku: 'TSH-U009',
          barcode: '89010010009',
          gender: 'Kids',
          material: 'Combed Cotton',
          supplierId: 'supp_colombo_tex',
          imagePath: 'asset:assets/images/products/tshirt_charcoal.jpg',
          description: 'Heavyweight soft-touch unisex and youth tee.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'XS', 'color': 'Charcoal', 'hex': '#374151', 'stock': 8, 'barcode': '890100100091'},
          {'size': 'S', 'color': 'Charcoal', 'hex': '#374151', 'stock': 10, 'barcode': '890100100092'},
          {'size': 'M', 'color': 'Black', 'hex': '#111827', 'stock': 8, 'barcode': '890100100093'},
          {'size': 'XXL', 'color': 'White', 'hex': '#F8FAFC', 'stock': 6, 'barcode': '890100100094'},
        ],
      },
      {
        'product': Product(
          id: 'prod_navy_pleated_skirt',
          name: 'Midi Pleated Fashion Skirt',
          category: 'Skirts',
          brand: 'KC Elegance',
          price: 3900.0,
          cost: 2100.0,
          stockQuantity: 14,
          sku: 'SKT-W010',
          barcode: '89010010010',
          gender: 'Women',
          material: 'Crepe Georgette',
          supplierId: 'supp_lanka_silk',
          imagePath: 'asset:assets/images/products/skirt_pleated.jpg',
          description: 'Knife-pleated flowing midi skirt.',
          createdAt: now,
          updatedAt: now,
        ),
        'variants': [
          {'size': 'S', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 5, 'barcode': '890100100101'},
          {'size': 'M', 'color': 'Navy Blue', 'hex': '#1E3A8A', 'stock': 6, 'barcode': '890100100102'},
          {'size': 'L', 'color': 'Black', 'hex': '#111827', 'stock': 3, 'barcode': '890100100103'},
        ],
      },
    ];

    for (final entry in demoEntries) {
      final prod = entry['product'] as Product;
      final existing = await getProductById(prod.id);
      if (existing != null) continue;

      final rawVariants = entry['variants'] as List<Map<String, dynamic>>;
      final variants = <ProductVariant>[];
      for (int i = 0; i < rawVariants.length; i++) {
        final rv = rawVariants[i];
        variants.add(
          ProductVariant(
            id: '${prod.id}_var_$i',
            productId: prod.id,
            size: rv['size'] as String,
            color: rv['color'] as String,
            colorHex: rv['hex'] as String,
            sku: '${prod.sku}-${rv['size']}-${(rv['color'] as String).substring(0, 3).toUpperCase()}',
            barcode: rv['barcode'] as String,
            stockQuantity: rv['stock'] as int,
            lowStockThreshold: prod.lowStockThreshold,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      await saveProductWithVariants(prod, variants);
    }
  }

  // ==========================================
  // --- Backup & Restore ---
  // ==========================================

  Future<String> backupDatabase(String destinationDirectory) async {
    final dbPath = await DBInitializer.getDatabaseFilePath();
    final dbFile = File(dbPath);
    if (!await dbFile.exists()) {
      throw Exception('Database file does not exist');
    }

    final now = DateTime.now();
    final timestamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final backupFileName = 'kc_store_backup_$timestamp.db';
    final targetPath = '$destinationDirectory${Platform.pathSeparator}$backupFileName';

    if (_database != null && _database!.isOpen) {
      await _database!.rawQuery('PRAGMA wal_checkpoint(FULL);');
    }

    await dbFile.copy(targetPath);
    return targetPath;
  }

  Future<void> restoreDatabase(String backupFilePath) async {
    final backupFile = File(backupFilePath);
    if (!await backupFile.exists()) {
      throw Exception('Backup file does not exist at $backupFilePath');
    }

    await close();

    final dbPath = await DBInitializer.getDatabaseFilePath();
    final currentDbFile = File(dbPath);
    if (await currentDbFile.exists()) {
      await currentDbFile.delete();
    }

    final walFile = File('$dbPath-wal');
    if (await walFile.exists()) await walFile.delete();
    final shmFile = File('$dbPath-shm');
    if (await shmFile.exists()) await shmFile.delete();

    await backupFile.copy(dbPath);
    _database = await initDatabase();
  }

  // ==========================================
  // --- Generic Helpers ---
  // ==========================================

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy, limit: limit);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return await db.transaction(action);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
