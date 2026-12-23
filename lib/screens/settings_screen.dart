import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../database/db_helper.dart';
import '../models/user.dart';
import '../providers/category_provider.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/product_provider.dart';
import '../providers/supplier_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storeNameCtrl = TextEditingController();
  final _storeAddressCtrl = TextEditingController();
  final _storePhoneCtrl = TextEditingController();
  final _storeEmailCtrl = TextEditingController();
  final _currencyCtrl = TextEditingController();
  final _taxRateCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _invoicePrefixCtrl = TextEditingController();
  final _receiptFooterCtrl = TextEditingController();

  List<User> _users = [];
  bool _isLoading = true;
  bool _isSavingSettings = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndUsers();
  }

  @override
  void dispose() {
    _storeNameCtrl.dispose();
    _storeAddressCtrl.dispose();
    _storePhoneCtrl.dispose();
    _storeEmailCtrl.dispose();
    _currencyCtrl.dispose();
    _taxRateCtrl.dispose();
    _thresholdCtrl.dispose();
    _invoicePrefixCtrl.dispose();
    _receiptFooterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettingsAndUsers() async {
    setState(() => _isLoading = true);
    final dbHelper = DBHelper();
    final map = await dbHelper.getAllSettings();
    final users = await dbHelper.getAllUsers();

    _storeNameCtrl.text = map['storeName'] ?? 'KC Store';
    _storeAddressCtrl.text = map['storeAddress'] ?? '123 Fashion Avenue, Colombo, Sri Lanka';
    _storePhoneCtrl.text = map['storePhone'] ?? '+94 11 234 5678';
    _storeEmailCtrl.text = map['storeEmail'] ?? 'info@kcstore.com';
    _currencyCtrl.text = map['currency'] ?? 'LKR';
    _taxRateCtrl.text = map['taxRate'] ?? '0.00';
    _thresholdCtrl.text = map['lowStockThreshold'] ?? '5';
    _invoicePrefixCtrl.text = map['invoicePrefix'] ?? 'INV';
    _receiptFooterCtrl.text = map['receiptFooter'] ?? 'Thank you for shopping with KC Store!';

    if (mounted) {
      setState(() {
        _users = users;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSavingSettings = true);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final dbHelper = DBHelper();
    final newSettings = {
      'storeName': _storeNameCtrl.text.trim(),
      'storeAddress': _storeAddressCtrl.text.trim(),
      'storePhone': _storePhoneCtrl.text.trim(),
      'storeEmail': _storeEmailCtrl.text.trim(),
      'currency': _currencyCtrl.text.trim().toUpperCase(),
      'taxRate': _taxRateCtrl.text.trim(),
      'lowStockThreshold': _thresholdCtrl.text.trim(),
      'invoicePrefix': _invoicePrefixCtrl.text.trim().toUpperCase(),
      'receiptFooter': _receiptFooterCtrl.text.trim(),
    };

    await dbHelper.updateSettings(newSettings);

    if (mounted) {
      dashboard.loadDashboardMetrics();
      setState(() => _isSavingSettings = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Store configuration saved successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _openCreateUserDialog() {
    final usernameCtrl = TextEditingController();
    final fullNameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String role = 'Cashier';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.cardWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Create Staff Account', style: AppTheme.titleStyle(size: 18)),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: usernameCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Username *', hint: 'e.g. cashier1'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Username required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: fullNameCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Full Name *', hint: 'e.g. Ruwan Silva'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: AppTheme.inputDecoration(label: 'Password *', hint: 'Min 6 chars'),
                    validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: AppTheme.inputDecoration(label: 'System Role'),
                    items: const [
                      DropdownMenuItem(value: 'Cashier', child: Text('Cashier (POS Only)')),
                      DropdownMenuItem(value: 'Administrator', child: Text('Administrator (Full Access)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setModalState(() => role = val);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final now = DateTime.now().toIso8601String();
                  final user = User(
                    id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
                    username: usernameCtrl.text.trim().toLowerCase(),
                    passwordHash: AuthService.hashPassword(passwordCtrl.text),
                    fullName: fullNameCtrl.text.trim(),
                    role: role,
                    isActive: true,
                    createdAt: now,
                    updatedAt: now,
                  );

                  final dialogNav = Navigator.of(ctx);
                  final messenger = ScaffoldMessenger.of(this.context);
                  try {
                    await DBHelper().createUser(user);
                    dialogNav.pop();
                    _loadSettingsAndUsers();
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Failed to create user: $e'), backgroundColor: AppColors.error),
                    );
                  }
                }
              },
              style: AppTheme.primaryButtonStyle(),
              child: const Text('Create User'),
            ),
          ],
        ),
      ),
    );
  }

  void _loadClothingDemoData() async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    final supplierProvider = Provider.of<SupplierProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Load Demo Clothing Data', style: AppTheme.titleStyle(size: 18)),
        content: Text(
          'This will populate your database with realistic Men\'s, Women\'s & Kids\' garments with product photos, XS–XXL size & color stock matrices, customers, and suppliers. Existing data will not be overwritten.',
          style: AppTheme.subtitleStyle(size: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: AppTheme.successButtonStyle(),
            child: const Text('LOAD DEMO DATA'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await DBHelper().seedFashionDemoCatalog();
    await productProvider.loadProducts();
    await categoryProvider.loadCategories();
    await customerProvider.loadCustomers();
    await supplierProvider.loadSuppliers();
    await dashboardProvider.loadDashboardMetrics();

    if (mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Demo fashion catalog, variants & contacts loaded successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _openChangePasswordDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const ChangePasswordDialog(),
    );

    if (result == true && mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed successfully'), backgroundColor: AppColors.success),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('System & Store Settings', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text('Manage store metadata, receipt templates, security PINs, and staff accounts', style: AppTheme.subtitleStyle()),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _loadClothingDemoData,
                  icon: const Icon(Icons.download_for_offline_outlined, size: 18),
                  label: const Text('LOAD CLOTHING DEMO DATA'),
                  style: AppTheme.successButtonStyle(),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Store Info Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.storefront, color: AppColors.primaryBright, size: 22),
                      const SizedBox(width: 8),
                      Text('Store & Receipt Information', style: AppTheme.titleStyle(size: 16)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _storeNameCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Store Name', hint: 'KC Store'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _storePhoneCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Store Phone', hint: '+94 11 234 5678'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _storeAddressCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Store Address', hint: 'Retail Street, Colombo'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _storeEmailCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Store Email', hint: 'info@kcstore.com'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _currencyCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Currency Symbol / Code', hint: 'LKR'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _taxRateCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Tax Rate (%)', hint: '0.00'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _thresholdCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Default Low-Stock Alert', hint: '5'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _invoicePrefixCtrl,
                          decoration: AppTheme.inputDecoration(label: 'Invoice Prefix', hint: 'INV'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _receiptFooterCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Receipt Footer Message', hint: 'Thank you for shopping!'),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _isSavingSettings ? null : _saveSettings,
                      icon: _isSavingSettings
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save, size: 18),
                      label: const Text('SAVE STORE CONFIGURATION'),
                      style: AppTheme.primaryButtonStyle(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Security Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.security, color: AppColors.warning, size: 22),
                      const SizedBox(width: 8),
                      Text('Security & Administrator Password', style: AppTheme.titleStyle(size: 16)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Update your login password and manage the offline recovery PIN.', style: AppTheme.subtitleStyle()),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _openChangePasswordDialog,
                    icon: const Icon(Icons.lock_reset, size: 18),
                    label: const Text('CHANGE PASSWORD'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Staff & User Management Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.manage_accounts, color: AppColors.primaryBright, size: 22),
                          const SizedBox(width: 8),
                          Text('Staff & User Management', style: AppTheme.titleStyle(size: 16)),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _openCreateUserDialog,
                        icon: const Icon(Icons.person_add, size: 16),
                        label: const Text('ADD USER'),
                        style: AppTheme.accentButtonStyle(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _users.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.border),
                    itemBuilder: (context, index) {
                      final u = _users[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: u.role == 'Administrator' ? AppColors.sidebar : AppColors.primaryBright,
                          child: Icon(u.role == 'Administrator' ? Icons.shield : Icons.person, color: Colors.white, size: 18),
                        ),
                        title: Text(u.fullName, style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                        subtitle: Text('Username: ${u.username} • Role: ${u.role}', style: AppTheme.subtitleStyle(size: 12)),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: u.isActive ? AppColors.successSoft : AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            u.isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              color: u.isActive ? AppColors.success : AppColors.error,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
