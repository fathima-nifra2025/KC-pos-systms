import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_theme.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CustomerProvider>(context, listen: false).loadCustomers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showCustomerDialog([Customer? customer]) {
    final isEditing = customer != null;
    final nameCtrl = TextEditingController(text: customer?.name ?? '');
    final phoneCtrl = TextEditingController(text: customer?.phone ?? '');
    final emailCtrl = TextEditingController(text: customer?.email ?? '');
    final addressCtrl = TextEditingController(text: customer?.address ?? '');
    final notesCtrl = TextEditingController(text: customer?.notes ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(isEditing ? Icons.edit : Icons.person_add, color: AppColors.primaryBright),
            const SizedBox(width: 10),
            Text(isEditing ? 'Edit Customer' : 'Add New Customer', style: AppTheme.titleStyle(size: 18)),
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
                    decoration: AppTheme.inputDecoration(label: 'Full Name *', hint: 'e.g. Anura Perera'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Phone Number', hint: 'e.g. +94 77 123 4567'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Email Address', hint: 'e.g. customer@example.com'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Address', hint: 'e.g. Colombo 03, Sri Lanka'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Notes / VIP Status', hint: 'Optional customer notes'),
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
                final cust = Customer(
                  id: isEditing ? customer.id : 'cust_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                  address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
                  notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  createdAt: customer?.createdAt ?? now,
                  updatedAt: now,
                );

                final provider = Provider.of<CustomerProvider>(context, listen: false);
                final dashboard = Provider.of<DashboardProvider>(context, listen: false);
                final dialogNav = Navigator.of(ctx);
                final success = isEditing ? await provider.updateCustomer(cust) : await provider.addCustomer(cust);

                if (success) {
                  dashboard.loadDashboardMetrics();
                  dialogNav.pop();
                }
              }
            },
            style: AppTheme.primaryButtonStyle(),
            child: Text(isEditing ? 'Save Changes' : 'Create Customer'),
          ),
        ],
      ),
    );
  }

  void _showPurchaseHistory(Customer customer) async {
    final provider = Provider.of<CustomerProvider>(context, listen: false);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final currency = dashboard.currency;

    await provider.loadPurchaseHistory(customer.id);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.history, color: AppColors.primaryBright),
                const SizedBox(width: 8),
                Text('Purchase History — ${customer.name}', style: AppTheme.titleStyle(size: 17)),
              ],
            ),
            IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: AppColors.textSecondary)),
          ],
        ),
        content: SizedBox(
          width: 600,
          height: 400,
          child: Consumer<CustomerProvider>(
            builder: (context, cp, _) {
              final history = cp.selectedCustomerHistory;
              if (history.isEmpty) {
                return Center(
                  child: Text('No previous purchases found for this customer.', style: AppTheme.subtitleStyle()),
                );
              }

              final totalSpent = history.fold(0.0, (sum, s) => sum + s.totalAmount);

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AppTheme.cardDecoration(color: AppColors.canvas, radius: 10, elevated: false),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text('Total Invoices: ${history.length}', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                        Text('Total Spent: $currency ${totalSpent.toStringAsFixed(2)}', style: GoogleFonts.inter(color: AppColors.success, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: history.length,
                      separatorBuilder: (_, _) => const Divider(color: AppColors.border),
                      itemBuilder: (context, index) {
                        final s = history[index];
                        final dateStr = s.timestamp.length >= 16 ? s.timestamp.substring(0, 16) : s.timestamp;
                        return ListTile(
                          title: Text(s.invoiceNumber, style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                          subtitle: Text('$dateStr • ${s.paymentMethod} • ${s.items.length} items', style: AppTheme.subtitleStyle(size: 12)),
                          trailing: Text('$currency ${s.totalAmount.toStringAsFixed(2)}', style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.w700)),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmDelete(Customer customer) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Delete Customer', style: AppTheme.titleStyle(size: 18)),
        content: Text('Are you sure you want to delete ${customer.name}?', style: AppTheme.subtitleStyle(size: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final provider = Provider.of<CustomerProvider>(context, listen: false);
              final dashboard = Provider.of<DashboardProvider>(context, listen: false);
              nav.pop();
              await provider.deleteCustomer(customer.id);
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
    final customerProvider = Provider.of<CustomerProvider>(context);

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
                    Text('Customer Directory', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text('Manage customer accounts, contacts, and purchase history', style: AppTheme.subtitleStyle()),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showCustomerDialog(),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('NEW CUSTOMER'),
                  style: AppTheme.primaryButtonStyle(),
                ),
              ],
            ),
            const SizedBox(height: 18),

            TextField(
              controller: _searchController,
              onChanged: (val) => customerProvider.setSearchQuery(val),
              decoration: AppTheme.inputDecoration(
                hint: 'Search customers by name, phone, or email...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: customerProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : customerProvider.customers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.people_outline, size: 54, color: AppColors.textMuted),
                              const SizedBox(height: 12),
                              Text('No customers found', style: AppTheme.titleStyle(size: 16)),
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
                                    DataColumn(label: Text('CUSTOMER NAME')),
                                    DataColumn(label: Text('PHONE')),
                                    DataColumn(label: Text('EMAIL')),
                                    DataColumn(label: Text('ADDRESS')),
                                    DataColumn(label: Text('ACTIONS')),
                                  ],
                                  rows: customerProvider.customers.map((c) {
                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 14,
                                                backgroundColor: AppColors.sidebar,
                                                child: Text(
                                                  c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(c.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                        DataCell(Text(c.phone ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(Text(c.email ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(Text(c.address ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: 'Purchase History',
                                                icon: const Icon(Icons.receipt_long, color: AppColors.primaryBright, size: 18),
                                                onPressed: () => _showPurchaseHistory(c),
                                              ),
                                              IconButton(
                                                tooltip: 'Edit Customer',
                                                icon: const Icon(Icons.edit_outlined, color: AppColors.warning, size: 18),
                                                onPressed: () => _showCustomerDialog(c),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete Customer',
                                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                                onPressed: () => _confirmDelete(c),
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
