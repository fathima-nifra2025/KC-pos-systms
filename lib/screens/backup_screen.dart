import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../database/db_helper.dart';
import '../providers/category_provider.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/product_provider.dart';
import '../providers/returns_provider.dart';
import '../providers/sales_provider.dart';
import '../providers/supplier_provider.dart';
import '../theme/app_theme.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isBackingUp = false;
  bool _isRestoring = false;
  String? _lastBackupPath;

  Future<void> _handleBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBackingUp = true);

    try {
      String? selectedDir = await FilePickerPlatform.instance.getDirectoryPath(dialogTitle: 'Select Backup Destination Folder');

      if (selectedDir == null) {
        Directory? defaultDir;
        try {
          defaultDir = await getDownloadsDirectory();
        } catch (_) {}
        defaultDir ??= await getApplicationDocumentsDirectory();
        selectedDir = defaultDir.path;
      }

      final backupPath = await DBHelper().backupDatabase(selectedDir);

      if (mounted) {
        setState(() {
          _isBackingUp = false;
          _lastBackupPath = backupPath;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text('Database backup created successfully at:\n$backupPath'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBackingUp = false);
        messenger.showSnackBar(
          SnackBar(content: Text('Backup failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _handleRestore() async {
    final messenger = ScaffoldMessenger.of(context);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    final supplierProvider = Provider.of<SupplierProvider>(context, listen: false);
    final salesProvider = Provider.of<SalesProvider>(context, listen: false);
    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    final returnsProvider = Provider.of<ReturnsProvider>(context, listen: false);

    final files = await FilePickerPlatform.instance.pickFiles(
      dialogTitle: 'Select KC Store SQLite Backup File (.db)',
      type: FileType.any,
    );

    if (files.isEmpty || files.first.path == null) return;
    final selectedFile = files.first.path!;

    if (!selectedFile.endsWith('.db')) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Invalid file format. Please select a valid SQLite .db backup file.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error),
            const SizedBox(width: 8),
            Text('Confirm Database Restore', style: AppTheme.titleStyle(size: 18)),
          ],
        ),
        content: Text(
          'WARNING: Restoring will overwrite all current sales, inventory, and product records with the data from:\n\n$selectedFile\n\nThis action cannot be undone. Are you sure?',
          style: AppTheme.subtitleStyle(size: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: AppTheme.dangerButtonStyle(),
            child: const Text('PROCEED RESTORE'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isRestoring = true);

    try {
      await DBHelper().restoreDatabase(selectedFile);

      await productProvider.loadProducts();
      await categoryProvider.loadCategories();
      await dashboardProvider.loadDashboardMetrics();
      await customerProvider.loadCustomers();
      await supplierProvider.loadSuppliers();
      await salesProvider.loadSales();
      await expenseProvider.loadExpenses();
      await returnsProvider.loadReturns();

      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Database restored successfully! All modules reloaded with backup data.'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Restore failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backup & Disaster Recovery', style: AppTheme.headingStyle(size: 25)),
                const SizedBox(height: 4),
                Text('100% offline local SQLite database snapshots and point-in-time recovery', style: AppTheme.subtitleStyle()),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                          child: const Icon(Icons.backup, color: AppColors.primaryBright, size: 32),
                        ),
                        const SizedBox(height: 16),
                        Text('Create Database Snapshot', style: AppTheme.titleStyle(size: 18)),
                        const SizedBox(height: 8),
                        Text(
                          'Export an exact copy of the active SQLite database to your Desktop, external USB drive, or local storage. Includes all products, size/color stock, invoices, users, and audit logs.',
                          style: AppTheme.subtitleStyle(size: 13),
                        ),
                        const SizedBox(height: 20),
                        if (_lastBackupPath != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.successBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('Last Backup: $_lastBackupPath', style: GoogleFonts.inter(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                                ),
                              ],
                            ),
                          ),
                        ElevatedButton.icon(
                          onPressed: _isBackingUp ? null : _handleBackup,
                          icon: _isBackingUp
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.download, size: 18),
                          label: Text(_isBackingUp ? 'CREATING SNAPSHOT...' : 'BACKUP DATABASE NOW'),
                          style: AppTheme.primaryButtonStyle(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),

                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: AppTheme.cardDecoration(color: AppColors.cardWhite, borderColor: AppColors.errorBorder),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(color: AppColors.errorSoft, shape: BoxShape.circle),
                          child: const Icon(Icons.settings_backup_restore, color: AppColors.error, size: 32),
                        ),
                        const SizedBox(height: 16),
                        Text('Restore From Snapshot', style: AppTheme.titleStyle(size: 18)),
                        const SizedBox(height: 8),
                        Text(
                          'Load a previous .db snapshot into KC Store POS. Use this in case of hardware replacement or rolling back accidental changes. All current session data will be replaced.',
                          style: AppTheme.subtitleStyle(size: 13),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.warningBorder),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text('Requires administrator privileges. Active database connection will briefly reset.', style: TextStyle(fontSize: 11, color: AppColors.textPrimary)),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isRestoring ? null : _handleRestore,
                          icon: _isRestoring
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.upload, size: 18),
                          label: Text(_isRestoring ? 'RESTORING DATABASE...' : 'SELECT .DB FILE & RESTORE'),
                          style: AppTheme.dangerButtonStyle(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
