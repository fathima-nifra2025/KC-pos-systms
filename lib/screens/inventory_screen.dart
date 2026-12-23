import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/product_provider.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import '../widgets/product_image.dart';
import '../widgets/stock_adjustment_dialog.dart';
import '../widgets/stock_history_dialog.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InventoryProvider>(context, listen: false).loadInventory();
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAdjustmentDialog(InventoryEntry entry) async {
    final inventoryProvider = Provider.of<InventoryProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    inventoryProvider.clearError();

    await showDialog<bool>(
      context: context,
      builder: (context) => StockAdjustmentDialog(
        product: entry.product,
        variant: entry.variant,
        onSave: ({required productId, String? variantId, required adjustmentType, required amount, reason}) async {
          final ok = await inventoryProvider.adjustStock(
            productId: productId,
            variantId: variantId,
            adjustmentType: adjustmentType,
            amount: amount,
            reason: reason,
          );
          if (ok) {
            productProvider.loadProducts();
            dashboardProvider.loadDashboardMetrics();
          } else if (inventoryProvider.errorMessage != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(inventoryProvider.errorMessage!), backgroundColor: AppColors.error),
            );
          }
          return ok;
        },
      ),
    );
  }

  void _openHistoryDialog(InventoryEntry entry) {
    final inventoryProvider = Provider.of<InventoryProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (context) => StockHistoryDialog(
        product: entry.product,
        fetchMovements: (id) => inventoryProvider.fetchStockMovements(id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final inventoryProvider = Provider.of<InventoryProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final isAdmin = authProvider.isAdmin;

    final currencyFormat = NumberFormat.currency(symbol: '${dashboard.currency} ', decimalDigits: 2);
    final categoryNames = ['All', ...categoryProvider.categories.map((c) => c.name)];
    final entries = inventoryProvider.entries;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Inventory & Size/Color Stock Alerts', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text(
                      'Track separate stock per garment size & color, low-stock alerts, and audit movement logs',
                      style: AppTheme.subtitleStyle(),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (inventoryProvider.lowStockAlertCount > 0)
                      Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.warningBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 17),
                            const SizedBox(width: 6),
                            Text(
                              '${inventoryProvider.lowStockAlertCount} Low/Out Alerts',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.warning),
                            ),
                          ],
                        ),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Refresh'),
                      onPressed: inventoryProvider.isLoading ? null : () => inventoryProvider.loadInventory(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Search, Category & Stock Alert Filters
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => inventoryProvider.setSearchQuery(val),
                    decoration: AppTheme.inputDecoration(
                      hint: 'Search garment, size, color, SKU, barcode...',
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
                      value: categoryNames.contains(inventoryProvider.selectedCategory)
                          ? inventoryProvider.selectedCategory
                          : 'All',
                      items: categoryNames.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat == 'All' ? 'All Categories' : cat, style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) inventoryProvider.setSelectedCategory(val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'All', label: Text('All')),
                    ButtonSegment(value: 'Low Stock', label: Text('Low Alerts')),
                    ButtonSegment(value: 'Out of Stock', label: Text('Out')),
                  ],
                  selected: {inventoryProvider.stockFilter},
                  onSelectionChanged: (sel) => inventoryProvider.setStockFilter(sel.first),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Data Table
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                child: inventoryProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : entries.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                Text('No Matching Inventory Items', style: AppTheme.titleStyle(size: 16)),
                              ],
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SingleChildScrollView(
                              child: SizedBox(
                                width: double.infinity,
                                child: DataTable(
                                  dataRowMinHeight: 58,
                                  dataRowMaxHeight: 66,
                                  columns: const [
                                    DataColumn(label: Text('GARMENT')),
                                    DataColumn(label: Text('SIZE')),
                                    DataColumn(label: Text('COLOR')),
                                    DataColumn(label: Text('SKU / BARCODE')),
                                    DataColumn(label: Text('PRICE')),
                                    DataColumn(label: Text('STOCK')),
                                    DataColumn(label: Text('STATUS')),
                                    DataColumn(label: Text('ACTIONS')),
                                  ],
                                  rows: entries.map((entry) {
                                    final p = entry.product;
                                    final status = inventoryProvider.getStockStatus(
                                      entry.stockQuantity,
                                      threshold: entry.threshold,
                                    );
                                    final statusColor = status == 'OUT OF STOCK'
                                        ? AppColors.error
                                        : status == 'LOW STOCK'
                                            ? AppColors.warning
                                            : AppColors.success;
                                    final statusBg = status == 'OUT OF STOCK'
                                        ? AppColors.errorSoft
                                        : status == 'LOW STOCK'
                                            ? AppColors.warningSoft
                                            : AppColors.successSoft;
                                    final swatchHex = entry.colorHex ?? FashionDefaults.resolveColorHex(entry.colorLabel);

                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Row(
                                            children: [
                                              ProductImageWidget(
                                                imagePath: p.imagePath,
                                                category: p.category,
                                                width: 40,
                                                height: 40,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              const SizedBox(width: 10),
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Text(p.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                                  Text(p.category, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.sidebar,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              entry.sizeLabel,
                                              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(
                                                  color: FashionAssets.parseHexColor(swatchHex),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: AppColors.borderStrong),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(entry.colorLabel, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textPrimary)),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(entry.sku ?? '—', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                                              if (entry.barcode != null)
                                                Text(entry.barcode!, style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted)),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          Text(currencyFormat.format(entry.price), style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                                        ),
                                        DataCell(
                                          Text(
                                            '${entry.stockQuantity}',
                                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15, color: statusColor),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: statusBg,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                                            ),
                                            child: Text(
                                              status,
                                              style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Row(
                                            children: [
                                              if (isAdmin)
                                                OutlinedButton.icon(
                                                  onPressed: () => _openAdjustmentDialog(entry),
                                                  icon: const Icon(Icons.edit_note, size: 16),
                                                  label: const Text('Adjust'),
                                                  style: AppTheme.outlineButtonStyle(
                                                    foregroundColor: AppColors.primaryBright,
                                                    borderColor: AppColors.primaryBorder,
                                                  ),
                                                ),
                                              const SizedBox(width: 6),
                                              IconButton(
                                                icon: const Icon(Icons.history, size: 18, color: AppColors.textSecondary),
                                                tooltip: 'View Stock History',
                                                onPressed: () => _openHistoryDialog(entry),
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
