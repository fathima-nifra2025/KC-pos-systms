import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/database/db_helper.dart';
import 'package:kc_store/models/user.dart';
import 'package:kc_store/providers/auth_provider.dart';
import 'package:kc_store/services/auth_service.dart';
import 'package:kc_store/utils/db_initializer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DBInitializer.initEngine();
  });

  group('Offline Authentication, Recovery PIN & Password Management Tests', () {
    late String testDbPath;
    late DBHelper dbHelper;

    setUp(() async {
      final tempDir = Directory.systemTemp.createTempSync('kc_store_auth_test_');
      testDbPath = '${tempDir.path}${Platform.pathSeparator}test_kc_store_auth.db';
      dbHelper = DBHelper();
      await dbHelper.initDatabase(customPath: testDbPath);
    });

    tearDown(() async {
      await dbHelper.close();
      final file = File(testDbPath);
      if (await file.exists()) {
        await file.delete();
      }
    });

    test('1. Default administrator account is created on database initialization', () async {
      final admin = await dbHelper.getUserByUsername('admin');
      expect(admin, isNotNull);
      expect(admin!.username, equals('admin'));
      expect(admin.role, equals('Administrator'));
      expect(admin.isActive, isTrue);
      // Password must be stored securely as a hash, not plain text
      expect(admin.passwordHash, isNot(equals('Admin@123')));
      expect(AuthService.verifyPassword('Admin@123', admin.passwordHash), isTrue);
    });

    test('2. Password hash verification works correctly', () {
      const plainText = 'Admin@123';
      final hash = AuthService.hashPassword(plainText);

      expect(AuthService.verifyPassword(plainText, hash), isTrue);
      expect(AuthService.verifyPassword('WrongPass', hash), isFalse);
    });

    test('3. Successful login with default administrator credentials (admin / Admin@123)', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      final success = await authProvider.login('admin', 'Admin@123');
      expect(success, isTrue);
      expect(authProvider.isLoggedIn, isTrue);
      expect(authProvider.currentUser, isNotNull);
      expect(authProvider.currentUser!.username, equals('admin'));
      expect(authProvider.isAdmin, isTrue);
      expect(authProvider.errorMessage, isNull);
    });

    test('4. Failed login with wrong password displays Invalid username or password', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      final success = await authProvider.login('admin', 'WrongPassword999');
      expect(success, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.errorMessage, equals('Invalid username or password'));
    });

    test('5. Failed login with unknown username displays Invalid username or password', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      final success = await authProvider.login('unknown_user', 'Admin@123');
      expect(success, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.errorMessage, equals('Invalid username or password'));
    });

    test('6. Initial recovery PIN is seeded to 1234 securely as a hash', () async {
      final storedPinHash = await dbHelper.getSetting('adminRecoveryPin');
      expect(storedPinHash, isNotNull);
      expect(storedPinHash, isNot(equals('1234'))); // Stored as hash
      expect(AuthService.verifyPassword('1234', storedPinHash!), isTrue);
    });

    test('7. Recovery PIN verification accepts 1234 and rejects incorrect PIN', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      // Correct PIN
      final valid = await authProvider.verifyRecoveryPin('1234');
      expect(valid, isTrue);
      expect(authProvider.errorMessage, isNull);

      // Incorrect PIN
      final invalid = await authProvider.verifyRecoveryPin('9999');
      expect(invalid, isFalse);
      expect(authProvider.errorMessage, equals('Incorrect recovery PIN'));
    });

    test('8. Offline password reset with recovery PIN enforces min 8 characters', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      final result = await authProvider.resetPasswordWithPin(
        pin: '1234',
        newPassword: 'short',
      );

      expect(result, isFalse);
      expect(authProvider.errorMessage, equals('Password must contain at least 8 characters'));
    });

    test('9. Full offline password reset flow and new password login', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      // 1. Reset password using recovery PIN 1234 to 'NewAdminPassword@2026'
      final resetSuccess = await authProvider.resetPasswordWithPin(
        pin: '1234',
        newPassword: 'NewAdminPassword@2026',
      );
      expect(resetSuccess, isTrue);

      // 2. Verify old password no longer works
      final oldLoginSuccess = await authProvider.login('admin', 'Admin@123');
      expect(oldLoginSuccess, isFalse);
      expect(authProvider.errorMessage, equals('Invalid username or password'));

      // 3. Verify new password logs in successfully
      final newLoginSuccess = await authProvider.login('admin', 'NewAdminPassword@2026');
      expect(newLoginSuccess, isTrue);
      expect(authProvider.isLoggedIn, isTrue);
      expect(authProvider.currentUser!.username, equals('admin'));
    });

    test('10. Change password inside authenticated session', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      // Log in first
      await authProvider.login('admin', 'Admin@123');
      expect(authProvider.isLoggedIn, isTrue);

      // Attempt change password with wrong current password
      final wrongCurrent = await authProvider.changePassword(
        currentPassword: 'WrongPassword!',
        newPassword: 'UpdatedSecret@999',
      );
      expect(wrongCurrent, isFalse);
      expect(authProvider.errorMessage, equals('Invalid username or password'));

      // Attempt change password with short new password
      final tooShort = await authProvider.changePassword(
        currentPassword: 'Admin@123',
        newPassword: 'short',
      );
      expect(tooShort, isFalse);
      expect(authProvider.errorMessage, equals('Password must contain at least 8 characters'));

      // Successfully change password
      final success = await authProvider.changePassword(
        currentPassword: 'Admin@123',
        newPassword: 'UpdatedSecret@999',
      );
      expect(success, isTrue);

      // Log out and log back in with updated password
      authProvider.logout();
      expect(authProvider.isLoggedIn, isFalse);

      final loginWithUpdated = await authProvider.login('admin', 'UpdatedSecret@999');
      expect(loginWithUpdated, isTrue);
      expect(authProvider.isLoggedIn, isTrue);
    });

    test('11. Role enforcement and RBAC checks for Administrator', () async {
      final authProvider = AuthProvider(dbHelper: dbHelper);

      // Admin login
      await authProvider.login('admin', 'Admin@123');
      expect(authProvider.isAdmin, isTrue);
      expect(authProvider.isCashier, isFalse);
      expect(authProvider.canAccess('pos'), isTrue);
      expect(authProvider.canAccess('settings'), isTrue);
      expect(authProvider.canAccess('reports'), isTrue);
      authProvider.logout();

      // Create cashier
      final now = DateTime.now().toIso8601String();
      final cashier = User(
        id: 'usr_cashier_test',
        username: 'cashier1',
        passwordHash: AuthService.hashPassword('Cashier@123'),
        fullName: 'Test Cashier',
        role: 'cashier',
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      await dbHelper.createUser(cashier);

      // Cashier login
      await authProvider.login('cashier1', 'Cashier@123');
      expect(authProvider.isCashier, isTrue);
      expect(authProvider.isAdmin, isFalse);
      expect(authProvider.canAccess('pos'), isTrue);
      expect(authProvider.canAccess('settings'), isFalse);
    });
  });
}
