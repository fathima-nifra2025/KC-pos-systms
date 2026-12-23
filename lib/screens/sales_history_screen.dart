import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/sale.dart';
import '../providers/dashboard_provider.dart';
import '../providers/sales_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/receipt_preview_dialog.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SalesProvider>(context, listen: false).loadSales();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showReceipt(Sale sale) {
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (_) => ReceiptPreviewDialog(
        sale: sale,
        currency: dashboard.currency,
      ),
    );
  }

  void _pickCustomDateRange() async {
    final salesProvider = Provider.of<SalesProvider>(context, listen: false);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && mounted) {
      salesProvider.setDateRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final salesProvider = Provider.of<SalesProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final currency = dashboard.currency;
    final sales = salesProvider.sales;

    final totalRevenue = sales.fold(0.0, (sum, s) => sum + s.totalAmount);
    final avgBasket = sales.isNotEmpty ? totalRevenue / sales.length : 0.0;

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
                    Text('Sales & Invoicing History', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text('Search previous transactions, inspect garments sold, reprint or save PDF receipts', style: AppTheme.subtitleStyle()),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () => salesProvider.loadSales(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('REFRESH'),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Metrics strip
            Row(
              children: [
                _buildMetricStripCard('Transactions', '${sales.length}', Icons.receipt_outlined, AppColors.primaryBright),
                const SizedBox(width: 14),
                _buildMetricStripCard('Total Revenue', '$currency ${totalRevenue.toStringAsFixed(2)}', Icons.payments_outlined, AppColors.success),
                const SizedBox(width: 14),
                _buildMetricStripCard('Avg Basket Size', '$currency ${avgBasket.toStringAsFixed(2)}', Icons.shopping_basket_outlined, AppColors.gold),
              ],
            ),
            const SizedBox(height: 18),

            // Filter Bar
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => salesProvider.setSearchQuery(val),
                    decoration: AppTheme.inputDecoration(
                      hint: 'Search invoice #, customer name, cashier...',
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
                      value: salesProvider.selectedPaymentMethod,
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All Payments', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem(value: 'Cash', child: Text('Cash Only', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem(value: 'Card', child: Text('Card Only', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem(value: 'Digital', child: Text('Digital Only', style: TextStyle(fontSize: 13))),
                      ],
                      onChanged: (val) {
                        if (val != null) salesProvider.setPaymentMethod(val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _pickCustomDateRange,
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text(
                    salesProvider.startDate == null
                        ? 'Date Range'
                        : '${salesProvider.startDate!.toIso8601String().substring(0, 10)} to ${salesProvider.endDate!.toIso8601String().substring(0, 10)}',
                  ),
                ),
                if (salesProvider.startDate != null || salesProvider.searchQuery.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () {
                      _searchController.clear();
                      salesProvider.clearFilters();
                    },
                    icon: const Icon(Icons.filter_alt_off, color: AppColors.error),
                    tooltip: 'Reset Filters',
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: salesProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : sales.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.receipt_long_outlined, size: 54, color: AppColors.textMuted),
                              const SizedBox(height: 12),
                              Text('No sales invoices found matching filter criteria', style: AppTheme.subtitleStyle()),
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
                                    DataColumn(label: Text('INVOICE #')),
                                    DataColumn(label: Text('DATE & TIME')),
                                    DataColumn(label: Text('CUSTOMER')),
                                    DataColumn(label: Text('PAYMENT')),
                                    DataColumn(label: Text('ITEMS')),
                                    DataColumn(label: Text('GRAND TOTAL')),
                                    DataColumn(label: Text('ACTION')),
                                  ],
                                  rows: sales.map((sale) {
                                    final isCash = sale.paymentMethod == 'Cash';
                                    final badgeColor = isCash ? AppColors.success : AppColors.primaryBright;
                                    final badgeBg = isCash ? AppColors.successSoft : AppColors.primarySoft;

                                    return DataRow(
                                      cells: [
                                        DataCell(Text(sale.invoiceNumber, style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.w700))),
                                        DataCell(Text(sale.timestamp.length >= 16 ? sale.timestamp.substring(0, 16) : sale.timestamp, style: AppTheme.subtitleStyle())),
                                        DataCell(Text(sale.customerName ?? 'Walk-in Customer', style: GoogleFonts.inter(fontWeight: FontWeight.w500))),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: badgeBg,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                                            ),
                                            child: Text(
                                              sale.paymentMethod,
                                              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: badgeColor),
                                            ),
                                          ),
                                        ),
                                        DataCell(Text('${sale.items.length} items', style: AppTheme.subtitleStyle())),
                                        DataCell(Text('$currency ${sale.totalAmount.toStringAsFixed(2)}', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                                        DataCell(
                                          ElevatedButton.icon(
                                            onPressed: () => _showReceipt(sale),
                                            icon: const Icon(Icons.receipt, size: 14),
                                            label: const Text('Receipt', style: TextStyle(fontSize: 12)),
                                            style: AppTheme.primaryButtonStyle(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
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

  Widget _buildMetricStripCard(String title, String value, IconData icon, Color color) {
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
