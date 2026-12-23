import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../providers/customer_provider.dart';
import '../theme/app_theme.dart';

class CustomerSelectDialog extends StatefulWidget {
  final Customer? currentCustomer;

  const CustomerSelectDialog({super.key, this.currentCustomer});

  @override
  State<CustomerSelectDialog> createState() => _CustomerSelectDialogState();
}

class _CustomerSelectDialogState extends State<CustomerSelectDialog> {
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

  void _showAddCustomerDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Quick Add Customer', style: AppTheme.titleStyle(size: 18)),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Customer Name *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Phone Number'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Email Address'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: AppTheme.inputDecoration(label: 'Address'),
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
                final newCust = Customer(
                  id: 'cust_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                  address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
                  createdAt: now,
                  updatedAt: now,
                );

                final custProvider = Provider.of<CustomerProvider>(context, listen: false);
                final dialogNav = Navigator.of(ctx);
                final parentNav = Navigator.of(context);
                final success = await custProvider.addCustomer(newCust);
                if (success && mounted) {
                  dialogNav.pop();
                  parentNav.pop(newCust);
                }
              }
            },
            style: AppTheme.accentButtonStyle(),
            child: const Text('Save & Select'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        width: 500,
        height: 560,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_search, color: AppColors.primaryBright, size: 24),
                    const SizedBox(width: 8),
                    Text('Select Customer', style: AppTheme.titleStyle(size: 18)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _showAddCustomerDialog,
                  icon: const Icon(Icons.person_add, size: 16),
                  label: const Text('New Customer'),
                  style: AppTheme.successButtonStyle(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: (val) => Provider.of<CustomerProvider>(context, listen: false).setSearchQuery(val),
              decoration: AppTheme.inputDecoration(
                hint: 'Search by name, phone, or email...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                fillColor: AppColors.canvas,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: widget.currentCustomer == null ? AppColors.primarySoft : AppColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: widget.currentCustomer == null ? AppColors.primaryBorder : AppColors.border),
              ),
              leading: const CircleAvatar(
                backgroundColor: AppColors.sidebar,
                child: Icon(Icons.person_outline, color: Colors.white),
              ),
              title: Text(
                'Walk-in Customer (Guest)',
                style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Quick retail billing without loyalty profile',
                style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
              ),
              trailing: widget.currentCustomer == null
                  ? const Icon(Icons.check_circle, color: AppColors.primaryBright)
                  : null,
              onTap: () => Navigator.pop(context, null),
            ),
            const SizedBox(height: 10),
            const Divider(color: AppColors.border),
            Expanded(
              child: Consumer<CustomerProvider>(
                builder: (context, custProvider, _) {
                  if (custProvider.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final customers = custProvider.customers;
                  if (customers.isEmpty) {
                    return Center(
                      child: Text('No customers found', style: AppTheme.subtitleStyle()),
                    );
                  }

                  return ListView.separated(
                    itemCount: customers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final c = customers[index];
                      final isSelected = widget.currentCustomer?.id == c.id;

                      return ListTile(
                        tileColor: isSelected ? AppColors.primarySoft : AppColors.canvas,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: isSelected ? AppColors.primaryBorder : AppColors.border),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryBright,
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(c.name, style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          c.phone ?? c.email ?? 'No contact info',
                          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                        ),
                        trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primaryBright) : null,
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
