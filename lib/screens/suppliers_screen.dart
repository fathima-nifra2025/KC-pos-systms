import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/supplier.dart';
import '../providers/dashboard_provider.dart';
import '../providers/supplier_provider.dart';
import '../theme/app_theme.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SupplierProvider>(context, listen: false).loadSuppliers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSupplierDialog([Supplier? supplier]) {
    final isEditing = supplier != null;
    final nameCtrl = TextEditingController(text: supplier?.supplierName ?? '');
    final companyCtrl = TextEditingController(text: supplier?.companyName ?? '');
    final phoneCtrl = TextEditingController(text: supplier?.phone ?? '');
    final emailCtrl = TextEditingController(text: supplier?.email ?? '');
    final addressCtrl = TextEditingController(text: supplier?.address ?? '');
    final notesCtrl = TextEditingController(text: supplier?.notes ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(isEditing ? Icons.edit : Icons.local_shipping, color: AppColors.primaryBright),
            const SizedBox(width: 10),
            Text(isEditing ? 'Edit Supplier' : 'Add New Supplier', style: AppTheme.titleStyle(size: 18)),
          ],
        ),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Supplier / Contact Person *', hint: 'e.g. Kamal Perera'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Supplier name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: companyCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Company Name', hint: 'e.g. Ceylon Garments Ltd'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Phone Number', hint: 'e.g. +94 11 987 6543'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Email Address', hint: 'e.g. supplier@textiles.com'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Office / Factory Address', hint: 'e.g. Katunayake Export Zone'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Notes / Terms', hint: 'Payment terms, delivery schedule'),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final now = DateTime.now().toIso8601String();
                final supp = Supplier(
                  id: isEditing ? supplier.id : 'supp_${DateTime.now().millisecondsSinceEpoch}',
                  supplierName: nameCtrl.text.trim(),
                  companyName: companyCtrl.text.trim().isEmpty ? null : companyCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                  address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
                  notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  createdAt: supplier?.createdAt ?? now,
                  updatedAt: now,
                );

                final provider = Provider.of<SupplierProvider>(context, listen: false);
                final dashboard = Provider.of<DashboardProvider>(context, listen: false);
                final dialogNav = Navigator.of(ctx);
                final success = isEditing ? await provider.updateSupplier(supp) : await provider.addSupplier(supp);

                if (success) {
                  dashboard.loadDashboardMetrics();
                  dialogNav.pop();
                }
              }
            },
            style: AppTheme.primaryButtonStyle(),
            child: Text(isEditing ? 'Save Changes' : 'Create Supplier'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Supplier supplier) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Delete Supplier', style: AppTheme.titleStyle(size: 18)),
        content: Text('Are you sure you want to delete ${supplier.supplierName}?', style: AppTheme.subtitleStyle(size: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final provider = Provider.of<SupplierProvider>(context, listen: false);
              final dashboard = Provider.of<DashboardProvider>(context, listen: false);
              nav.pop();
              await provider.deleteSupplier(supplier.id);
              dashboard.loadDashboardMetrics();
            },
            style: AppTheme.dangerButtonStyle(),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final supplierProvider = Provider.of<SupplierProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Padding(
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
                    Text('Garment & Fabric Suppliers', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text('Manage clothing manufacturers, wholesale vendors, and supply contacts', style: AppTheme.subtitleStyle()),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showSupplierDialog(),
                  icon: const Icon(Icons.add_business, size: 18),
                  label: const Text('NEW SUPPLIER'),
                  style: AppTheme.primaryButtonStyle(),
                ),
              ],
            ),
            const SizedBox(height: 18),

            TextField(
              controller: _searchController,
              onChanged: (val) => supplierProvider.setSearchQuery(val),
              decoration: AppTheme.inputDecoration(
                hint: 'Search suppliers by name, company, or phone...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: supplierProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : supplierProvider.suppliers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.local_shipping_outlined, size: 54, color: AppColors.textMuted),
                              const SizedBox(height: 12),
                              Text('No suppliers registered', style: AppTheme.titleStyle(size: 16)),
                            ],
                          ),
                        )
                      : Container(
                          decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SingleChildScrollView(
                              child: SizedBox(
                                width: double.infinity,
                                child: DataTable(
                                  columns: const [
                                    DataColumn(label: Text('SUPPLIER NAME')),
                                    DataColumn(label: Text('COMPANY')),
                                    DataColumn(label: Text('PHONE')),
                                    DataColumn(label: Text('EMAIL')),
                                    DataColumn(label: Text('ACTIONS')),
                                  ],
                                  rows: supplierProvider.suppliers.map((s) {
                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Row(
                                            children: [
                                              const CircleAvatar(
                                                radius: 14,
                                                backgroundColor: AppColors.sidebar,
                                                child: Icon(Icons.business, size: 14, color: Colors.white),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(s.supplierName, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                        DataCell(Text(s.companyName ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(Text(s.phone ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(Text(s.email ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: 'Edit Supplier',
                                                icon: const Icon(Icons.edit_outlined, color: AppColors.warning, size: 18),
                                                onPressed: () => _showSupplierDialog(s),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete Supplier',
                                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                                onPressed: () => _confirmDelete(s),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
