import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/sale.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/product_provider.dart';
import '../providers/supplier_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/receipt_preview_dialog.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<String>? onNavigateToTab;

  const DashboardScreen({super.key, this.onNavigateToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DashboardProvider>(context, listen: false).loadDashboardMetrics();
    });
  }

  void _showSaleReceipt(Map<String, dynamic> saleMap) {
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final sale = Sale(
      id: saleMap['id'] as String,
      invoiceNumber: saleMap['invoiceNumber'] as String,
      customerId: saleMap['customerId'] as String?,
      customerName: saleMap['customerName'] as String?,
      totalAmount: (saleMap['totalAmount'] as num).toDouble(),
      taxAmount: (saleMap['taxAmount'] as num).toDouble(),
      discountAmount: (saleMap['discountAmount'] as num).toDouble(),
      paymentMethod: saleMap['paymentMethod'] as String,
      amountTendered: (saleMap['amountTendered'] as num).toDouble(),
      changeGiven: (saleMap['changeGiven'] as num).toDouble(),
      timestamp: saleMap['timestamp'] as String,
      cashierName: saleMap['cashierName'] as String?,
    );

    showDialog(
      context: context,
      builder: (_) => ReceiptPreviewDialog(
        sale: sale,
        currency: dashboard.currency,
      ),
    );
  }

  Future<void> _seedSampleCatalog() async {
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final prodProvider = Provider.of<ProductProvider>(context, listen: false);
    final catProvider = Provider.of<CategoryProvider>(context, listen: false);
    final custProvider = Provider.of<CustomerProvider>(context, listen: false);
    final suppProvider = Provider.of<SupplierProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    await dashboard.seedDemoCatalog();
    await Future.wait([
      prodProvider.loadProducts(),
      catProvider.loadCategories(),
      custProvider.loadCustomers(),
      suppProvider.loadSuppliers(),
    ]);

    if (mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Loaded Men\'s, Women\'s & Kids\' fashion catalog with size & color stock!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final dashboard = Provider.of<DashboardProvider>(context);
    final isAdmin = authProvider.isAdmin;

    final currencyFormat = NumberFormat.currency(
      symbol: '${dashboard.currency} ',
      decimalDigits: 2,
    );

    final todayFormatted = DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header Bar
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Boutique Executive Dashboard',
                          style: AppTheme.headingStyle(size: 25),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: Text(
                            'OFFLINE LIVE',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Welcome back, ${user?.fullName ?? user?.username ?? 'Staff'} • $todayFormatted',
                      style: AppTheme.subtitleStyle(size: 13),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAdmin && dashboard.totalProducts == 0) ...[
                      OutlinedButton.icon(
                        onPressed: dashboard.isLoading ? null : _seedSampleCatalog,
                        icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                        label: const Text('LOAD SAMPLE CATALOG'),
                        style: AppTheme.outlineButtonStyle(
                          foregroundColor: AppColors.primary,
                          borderColor: AppColors.primaryBorder,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: dashboard.isLoading ? null : () => dashboard.refresh(),
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Refresh'),
                      style: AppTheme.outlineButtonStyle(),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        widget.onNavigateToTab?.call('pos');
                      },
                      icon: const Icon(Icons.point_of_sale, size: 18),
                      label: const Text('OPEN POS REGISTER'),
                      style: AppTheme.successButtonStyle(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Quick Empty-Catalog Onboarding Banner
            if (isAdmin && dashboard.totalProducts == 0 && !dashboard.isLoading) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.checkroom, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your KC STORE Fashion Catalog is Empty',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Load our ready-to-sell Men\'s, Women\'s & Kids\' collection with product photos, XS–XXL sizes, colors, and barcodes in one click, or add products manually.',
                            style: GoogleFonts.inter(fontSize: 12, color: AppColors.sidebarMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: _seedSampleCatalog,
                      icon: const Icon(Icons.download_done_rounded, size: 18),
                      label: const Text('Load Demo Collection'),
                      style: AppTheme.accentButtonStyle(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],

            // Error notification if present
            if (dashboard.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.errorBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        dashboard.errorMessage!,
                        style: GoogleFonts.inter(color: AppColors.error, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Responsive KPI Stat Cards
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width > 1350
                    ? 4
                    : (width > 920 ? 3 : (width > 560 ? 2 : 1));
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  childAspectRatio: width > 1350 ? 2.0 : 2.1,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatCard(
                      title: "Today's Revenue",
                      value: currencyFormat.format(dashboard.todayRevenue),
                      icon: Icons.payments_outlined,
                      accentColor: AppColors.success,
                      subtitle: "${dashboard.todayTransactions} completed sales today",
                      onTap: () => widget.onNavigateToTab?.call('sales_history'),
                    ),
                    StatCard(
                      title: "Gross Profit (Today)",
                      value: currencyFormat.format(dashboard.grossProfit),
                      icon: Icons.trending_up_rounded,
                      accentColor: AppColors.primaryBright,
                      subtitle: "Revenue minus garment cost",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('reports') : null,
                    ),
                    StatCard(
                      title: "Net Profit (Today)",
                      value: currencyFormat.format(dashboard.netProfit),
                      icon: Icons.savings_outlined,
                      accentColor: dashboard.netProfit >= 0 ? AppColors.success : AppColors.error,
                      subtitle: "Expenses: ${currencyFormat.format(dashboard.totalExpenses)}",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('reports') : null,
                    ),
                    StatCard(
                      title: "Low & Out-of-Stock Alerts",
                      value: '${dashboard.lowStockAlertCount}',
                      icon: Icons.warning_amber_rounded,
                      accentColor: dashboard.lowStockAlertCount > 0 ? AppColors.warning : AppColors.success,
                      subtitle: "${dashboard.outOfStockProducts} products out of stock",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('inventory') : null,
                    ),
                    StatCard(
                      title: "Clothing Products",
                      value: dashboard.totalProducts.toString(),
                      icon: Icons.checkroom_outlined,
                      accentColor: AppColors.purple,
                      subtitle: "Men's, Women's & Kids' catalog",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('products') : null,
                    ),
                    StatCard(
                      title: "Today's Transactions",
                      value: dashboard.todayTransactions.toString(),
                      icon: Icons.receipt_long_outlined,
                      accentColor: AppColors.primary,
                      subtitle: "POS receipts issued today",
                      onTap: () => widget.onNavigateToTab?.call('sales_history'),
                    ),
                    StatCard(
                      title: "Registered Customers",
                      value: dashboard.totalCustomers.toString(),
                      icon: Icons.people_outline,
                      accentColor: const Color(0xFF0891B2),
                      subtitle: "Active customer directory",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('customers') : null,
                    ),
                    StatCard(
                      title: "Suppliers & Overheads",
                      value: '${dashboard.totalSuppliers}',
                      icon: Icons.local_shipping_outlined,
                      accentColor: AppColors.gold,
                      subtitle: "Today's expenses: ${currencyFormat.format(dashboard.totalExpenses)}",
                      onTap: isAdmin ? () => widget.onNavigateToTab?.call('suppliers') : null,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Two-Column Analytical Section (Responsive)
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 980;
                final leftCol = Column(
                  children: [
                    _buildBestSellersCard(dashboard, currencyFormat),
                    const SizedBox(height: 20),
                    _buildDepartmentMixCard(dashboard, currencyFormat),
                  ],
                );
                final rightCol = Column(
                  children: [
                    _buildLowStockAlertsCard(dashboard, isAdmin),
                    const SizedBox(height: 20),
                    _buildRecentSalesCard(dashboard, currencyFormat),
                  ],
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: leftCol),
                      const SizedBox(width: 20),
                      Expanded(flex: 5, child: rightCol),
                    ],
                  );
                }
                return Column(
                  children: [
                    leftCol,
                    const SizedBox(height: 20),
                    rightCol,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBestSellersCard(DashboardProvider dashboard, NumberFormat currencyFormat) {
    return Container(
      decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('Best-Selling Garments', style: AppTheme.titleStyle(size: 15)),
                  ],
                ),
                Text(
                  'All Time',
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          dashboard.topSellingProducts.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.checkroom_outlined, size: 36, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        Text('No sales recorded yet', style: AppTheme.subtitleStyle()),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.topSellingProducts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final item = dashboard.topSellingProducts[index];
                    final totalRev = (item['totalRevenue'] as num? ?? 0).toDouble();
                    final imagePath = item['imagePath'] as String?;
                    final category = item['category'] as String? ?? 'Apparel';
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                      leading: ProductImageWidget(
                        imagePath: imagePath,
                        category: category,
                        width: 44,
                        height: 44,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      title: Text(
                        item['productName'] as String? ?? 'Item',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        '${item['totalSold']} units sold • $category',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      trailing: Text(
                        currencyFormat.format(totalRev),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildDepartmentMixCard(DashboardProvider dashboard, NumberFormat currencyFormat) {
    final deptTotals = <String, double>{};
    for (final row in dashboard.departmentBreakdown) {
      final dept = row['department'] as String? ?? 'Unisex';
      final rev = (row['revenue'] as num? ?? 0).toDouble();
      deptTotals[dept] = (deptTotals[dept] ?? 0.0) + rev;
    }
    final grand = deptTotals.values.fold<double>(0.0, (a, b) => a + b);

    return Container(
      decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.purpleSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.pie_chart_outline_rounded, color: AppColors.purple, size: 18),
              ),
              const SizedBox(width: 10),
              Text('Department Mix (30 Days)', style: AppTheme.titleStyle(size: 15)),
            ],
          ),
          const SizedBox(height: 16),
          if (deptTotals.isEmpty)
            Text(
              'Complete POS checkouts to view Men\'s, Women\'s & Kids\' revenue breakdown.',
              style: AppTheme.subtitleStyle(size: 12),
            )
          else
            ...deptTotals.entries.map((e) {
              final ratio = grand > 0 ? (e.value / grand).clamp(0.0, 1.0) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          e.key,
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        Text(
                          '${currencyFormat.format(e.value)} (${(ratio * 100).toStringAsFixed(0)}%)',
                          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceMuted,
                        color: e.key == 'Women'
                            ? AppColors.purple
                            : e.key == 'Men'
                                ? AppColors.primaryBright
                                : AppColors.success,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLowStockAlertsCard(DashboardProvider dashboard, bool isAdmin) {
    final alerts = dashboard.lowStockAlerts.take(5).toList();
    return Container(
      decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.inventory_2_outlined, color: AppColors.warning, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('Low-Stock Size & Color Alerts', style: AppTheme.titleStyle(size: 15)),
                  ],
                ),
                if (isAdmin)
                  TextButton(
                    onPressed: () => widget.onNavigateToTab?.call('inventory'),
                    child: const Text('Manage Stock'),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          alerts.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'All active garments & variants are well stocked',
                        style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: alerts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final alert = alerts[index];
                    final prod = alert['product'] as Product;
                    final variant = alert['variant'] as ProductVariant?;
                    final qty = alert['stockQuantity'] as int;
                    final isOut = qty <= 0;

                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      leading: ProductImageWidget(
                        imagePath: prod.imagePath,
                        category: prod.category,
                        width: 38,
                        height: 38,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      title: Text(
                        prod.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      subtitle: Text(
                        variant != null
                            ? 'Size ${variant.size} • ${variant.color}'
                            : '${prod.category} • ${prod.size ?? "Standard"}',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOut ? AppColors.errorSoft : AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isOut ? AppColors.errorBorder : AppColors.warningBorder),
                        ),
                        child: Text(
                          isOut ? 'OUT OF STOCK' : '$qty left',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isOut ? AppColors.error : AppColors.warning,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildRecentSalesCard(DashboardProvider dashboard, NumberFormat currencyFormat) {
    return Container(
      decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.history, color: AppColors.primaryBright, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('Recent Sales', style: AppTheme.titleStyle(size: 15)),
                  ],
                ),
                TextButton(
                  onPressed: () => widget.onNavigateToTab?.call('sales_history'),
                  child: const Text('View All'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          dashboard.recentSales.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(28.0),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.receipt_long_outlined, size: 36, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        Text('No recent sales transactions', style: AppTheme.subtitleStyle()),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.recentSales.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final sale = dashboard.recentSales[index];
                    final amount = (sale['totalAmount'] as num).toDouble();
                    final invoice = sale['invoiceNumber'] as String;
                    final timestamp = sale['timestamp'] as String;
                    final method = sale['paymentMethod'] as String;
                    final timeText = timestamp.length >= 16 ? timestamp.substring(0, 16).replaceFirst('T', ' ') : timestamp;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      title: Text(
                        invoice,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 13),
                      ),
                      subtitle: Text(
                        '$method • $timeText',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currencyFormat.format(amount),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.receipt_outlined, color: AppColors.primaryBright, size: 18),
                            tooltip: 'View / Print Receipt',
                            onPressed: () => _showSaleReceipt(sale),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
