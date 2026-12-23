import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<String> _expenseCategories = [
    'Store Rent',
    'Electricity & Utilities',
    'Staff Wages & Commission',
    'Tailoring & Alteration',
    'Packaging & Shopping Bags',
    'Shipping & Logistics',
    'Advertising & Marketing',
    'Store Maintenance',
    'Office Supplies',
    'Other Expenses',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ExpenseProvider>(context, listen: false).loadExpenses();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showExpenseDialog([Expense? expense]) {
    final isEditing = expense != null;
    String selectedCategory = expense?.category ?? _expenseCategories.first;
    final descCtrl = TextEditingController(text: expense?.description ?? '');
    final amountCtrl = TextEditingController(text: expense != null ? expense.amount.toStringAsFixed(2) : '');
    final dateCtrl = TextEditingController(
      text: expense?.date ?? DateTime.now().toIso8601String().substring(0, 10),
    );
    final refCtrl = TextEditingController(text: expense?.referenceNumber ?? '');
    final notesCtrl = TextEditingController(text: expense?.notes ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            backgroundColor: AppColors.cardWhite,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(isEditing ? Icons.edit : Icons.add_circle, color: AppColors.error),
                const SizedBox(width: 10),
                Text(isEditing ? 'Edit Operating Expense' : 'Add Operating Expense', style: AppTheme.titleStyle(size: 18)),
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
                      DropdownButtonFormField<String>(
                        initialValue: _expenseCategories.contains(selectedCategory) ? selectedCategory : _expenseCategories.first,
                        decoration: AppTheme.inputDecoration(label: 'Expense Category *'),
                        items: _expenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedCategory = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: AppTheme.inputDecoration(label: 'Amount *', hint: '0.00'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Amount is required';
                          final numVal = double.tryParse(v);
                          if (numVal == null || numVal <= 0) return 'Enter a valid amount';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: dateCtrl,
                        decoration: AppTheme.inputDecoration(label: 'Date (YYYY-MM-DD) *', hint: 'YYYY-MM-DD'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Date is required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: refCtrl,
                        decoration: AppTheme.inputDecoration(label: 'Voucher / Receipt #', hint: 'e.g. VCH-0045'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descCtrl,
                        decoration: AppTheme.inputDecoration(label: 'Description / Payee', hint: 'e.g. Monthly rent to landlord'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: AppTheme.inputDecoration(label: 'Additional Notes', hint: 'Optional notes'),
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
                    final exp = Expense(
                      id: isEditing ? expense.id : 'exp_${DateTime.now().millisecondsSinceEpoch}',
                      category: selectedCategory,
                      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                      amount: double.parse(amountCtrl.text.trim()),
                      date: dateCtrl.text.trim(),
                      referenceNumber: refCtrl.text.trim().isEmpty ? null : refCtrl.text.trim(),
                      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                      createdAt: expense?.createdAt ?? now,
                    );

                    final provider = Provider.of<ExpenseProvider>(this.context, listen: false);
                    final dashboard = Provider.of<DashboardProvider>(this.context, listen: false);
                    final dialogNav = Navigator.of(ctx);

                    final success = isEditing ? await provider.updateExpense(exp) : await provider.addExpense(exp);
                    if (success) {
                      dashboard.loadDashboardMetrics();
                      dialogNav.pop();
                    }
                  }
                },
                style: AppTheme.dangerButtonStyle(),
                child: Text(isEditing ? 'Save Changes' : 'Record Expense'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(Expense expense) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Delete Expense', style: AppTheme.titleStyle(size: 18)),
        content: Text('Are you sure you want to delete this expense of ${expense.amount}?', style: AppTheme.subtitleStyle(size: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final p = Provider.of<ExpenseProvider>(context, listen: false);
              final d = Provider.of<DashboardProvider>(context, listen: false);
              nav.pop();
              await p.deleteExpense(expense.id);
              d.loadDashboardMetrics();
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
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final currency = dashboard.currency;
    final expenses = expenseProvider.expenses;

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
                    Text('Store Operating Expenses', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text('Track shop overheads, staff wages, electricity, packaging, and net profit deductions', style: AppTheme.subtitleStyle()),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showExpenseDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('NEW EXPENSE'),
                  style: AppTheme.dangerButtonStyle(),
                ),
              ],
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                _buildMetricCard("Today's Overheads", '$currency ${expenseProvider.todayTotal.toStringAsFixed(2)}', Icons.today, AppColors.error),
                const SizedBox(width: 14),
                _buildMetricCard('Total Overheads in View', '$currency ${expenseProvider.filteredTotalAmount.toStringAsFixed(2)}', Icons.account_balance_wallet, AppColors.warning),
                const SizedBox(width: 14),
                _buildMetricCard('Records Logged', '${expenses.length}', Icons.receipt_long, AppColors.primaryBright),
              ],
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => expenseProvider.setSearchQuery(val),
                    decoration: AppTheme.inputDecoration(
                      hint: 'Search expense description, category, reference #...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: AppTheme.cardDecoration(color: AppColors.cardWhite, radius: 10, elevated: false),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: expenseProvider.selectedCategory,
                      items: ['All', ..._expenseCategories].map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) expenseProvider.setSelectedCategory(val);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: expenseProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : expenses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.account_balance_wallet_outlined, size: 54, color: AppColors.textMuted),
                              const SizedBox(height: 12),
                              Text('No expenses recorded', style: AppTheme.subtitleStyle()),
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
                                    DataColumn(label: Text('DATE')),
                                    DataColumn(label: Text('CATEGORY')),
                                    DataColumn(label: Text('DESCRIPTION')),
                                    DataColumn(label: Text('VOUCHER / REF')),
                                    DataColumn(label: Text('AMOUNT')),
                                    DataColumn(label: Text('ACTIONS')),
                                  ],
                                  rows: expenses.map((exp) {
                                    return DataRow(
                                      cells: [
                                        DataCell(Text(exp.date, style: AppTheme.subtitleStyle())),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.errorSoft,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: AppColors.errorBorder),
                                            ),
                                            child: Text(exp.category, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
                                          ),
                                        ),
                                        DataCell(Text(exp.description ?? '—', style: GoogleFonts.inter(fontWeight: FontWeight.w500))),
                                        DataCell(Text(exp.referenceNumber ?? '—', style: AppTheme.subtitleStyle())),
                                        DataCell(
                                          Text('$currency ${exp.amount.toStringAsFixed(2)}', style: GoogleFonts.poppins(color: AppColors.error, fontWeight: FontWeight.w700)),
                                        ),
                                        DataCell(
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: 'Edit Expense',
                                                icon: const Icon(Icons.edit_outlined, color: AppColors.warning, size: 18),
                                                onPressed: () => _showExpenseDialog(exp),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete Expense',
                                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                                onPressed: () => _confirmDelete(exp),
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

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
