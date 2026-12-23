import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final DBHelper _dbHelper;
  final AuthService _authService;

  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({DBHelper? dbHelper, AuthService? authService})
      : _dbHelper = dbHelper ?? DBHelper(),
        _authService = authService ?? AuthService();

  User? get currentUser => _authService.currentUser;
  bool get isLoggedIn => _authService.isLoggedIn;
  bool get isAdmin => _authService.isAdmin;
  bool get isCashier => _authService.isCashier;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Role-based permission verification
  bool canAccess(String feature) {
    return _authService.canAccess(feature);
  }

  /// Clears any lingering error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Authenticate user against SQLite database using salt + SHA-256 hash
  Future<bool> login(String username, String password) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      _errorMessage = 'Username is required';
      notifyListeners();
      return false;
    }

    if (password.isEmpty) {
      _errorMessage = 'Password is required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _dbHelper.getUserByUsername(cleanUsername);

      if (user == null) {
        _errorMessage = 'Invalid username or password';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (!user.isActive) {
        _errorMessage = 'Account is inactive';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final isPasswordValid = AuthService.verifyPassword(password, user.passwordHash);

      if (!isPasswordValid) {
        _errorMessage = 'Invalid username or password';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _authService.setCurrentUser(user);
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Login failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Log out current active user
  void logout() {
    _authService.clearSession();
    _errorMessage = null;
    notifyListeners();
  }

  /// Verify offline recovery PIN
  Future<bool> verifyRecoveryPin(String pin) async {
    final cleanPin = pin.trim();
    if (cleanPin.isEmpty) {
      _errorMessage = 'Incorrect recovery PIN';
      notifyListeners();
      return false;
    }

    try {
      final isValid = await _dbHelper.verifyRecoveryPin(cleanPin);
      if (!isValid) {
        _errorMessage = 'Incorrect recovery PIN';
        notifyListeners();
        return false;
      }
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Verification error: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Reset administrator password offline using recovery PIN
  Future<bool> resetPasswordWithPin({
    required String pin,
    required String newPassword,
    String username = 'admin',
  }) async {
    final cleanPin = pin.trim();
    if (cleanPin.isEmpty) {
      _errorMessage = 'Incorrect recovery PIN';
      notifyListeners();
      return false;
    }

    final isPinValid = await _dbHelper.verifyRecoveryPin(cleanPin);
    if (!isPinValid) {
      _errorMessage = 'Incorrect recovery PIN';
      notifyListeners();
      return false;
    }

    if (newPassword.length < 8) {
      _errorMessage = 'Password must contain at least 8 characters';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _dbHelper.resetAdminPassword(newPassword);
      _isLoading = false;
      if (!success) {
        _errorMessage = 'Failed to reset password. Administrator not found.';
        notifyListeners();
        return false;
      }
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Password reset failed: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Change password for authenticated active session
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      _errorMessage = 'No active user session';
      notifyListeners();
      return false;
    }

    final isCurrentValid = AuthService.verifyPassword(currentPassword, user.passwordHash);
    if (!isCurrentValid) {
      _errorMessage = 'Invalid username or password';
      notifyListeners();
      return false;
    }

    if (newPassword.length < 8) {
      _errorMessage = 'Password must contain at least 8 characters';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newHash = AuthService.hashPassword(newPassword);
      await _dbHelper.changeUserPassword(user.id, newHash);
      final updatedUser = user.copyWith(
        passwordHash: newHash,
        updatedAt: DateTime.now().toIso8601String(),
      );
      _authService.setCurrentUser(updatedUser);
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to update password: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Update administrator recovery PIN
  Future<bool> updateRecoveryPin({
    required String currentPin,
    required String newPin,
  }) async {
    final isCurrentValid = await _dbHelper.verifyRecoveryPin(currentPin.trim());
    if (!isCurrentValid) {
      _errorMessage = 'Incorrect recovery PIN';
      notifyListeners();
      return false;
    }

    if (newPin.trim().isEmpty) {
      _errorMessage = 'New recovery PIN cannot be empty';
      notifyListeners();
      return false;
    }

    try {
      await _dbHelper.updateAdminRecoveryPin(newPin.trim());
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update recovery PIN: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Verify active session state (runtime verification)
  Future<void> checkSession() async {
    if (_authService.currentUser != null) {
      final freshUser = await _dbHelper.getUserById(_authService.currentUser!.id);
      if (freshUser == null || !freshUser.isActive) {
        logout();
      } else {
        _authService.setCurrentUser(freshUser);
        notifyListeners();
      }
    }
  }
}
