import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DBInitializer {
  /// Initializes SQLite FFI engine for desktop platforms (Windows/Linux/macOS)
  static void initEngine() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  /// Resolves the absolute database file path in local AppData/Application Support directory
  static Future<String> getDatabaseFilePath({String dbName = 'kc_store_pos.db'}) async {
    final baseDir = await getApplicationSupportDirectory();
    final dbDir = Directory(join(baseDir.path, 'KC Store', 'Database'));
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }
    return join(dbDir.path, dbName);
  }
}
