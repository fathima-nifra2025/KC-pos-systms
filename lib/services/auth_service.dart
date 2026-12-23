import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/user.dart';

class AuthService {
  static const String _salt = 'KC_STORE_OFFLINE_SALT_2026';

  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin {
    final role = _currentUser?.role.toLowerCase();
    return role == 'admin' || role == 'administrator';
  }
  bool get isCashier => _currentUser?.role.toLowerCase() == 'cashier';

  /// Hashes plain text password securely using SHA-256 and app salt
  static String hashPassword(String password) {
    final bytes = utf8.encode('$password$_salt');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verifies plain text password against stored hash
  static bool verifyPassword(String password, String storedHash) {
    return hashPassword(password) == storedHash;
  }

  void setCurrentUser(User? user) {
    _currentUser = user;
  }

  void clearSession() {
    _currentUser = null;
  }

  /// Role-based permission checker
  bool canAccess(String feature) {
    if (_currentUser == null) return false;
    if (!_currentUser!.isActive) return false;
    if (isAdmin) return true;

    // Cashier allowed features
    const cashierPermitted = {
      'pos',
      'product_search',
      'cart',
      'checkout',
      'receipt',
      'limited_sales_history',
    };

    return cashierPermitted.contains(feature.toLowerCase());
  }
}
