import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/store_attributes.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/product_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/product_dialog.dart';
import '../widgets/product_image.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddProductDialog() async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    productProvider.clearError();

    await showDialog<bool>(
      context: context,
      builder: (context) => ProductDialog(
        onSave: (product) async {
          final ok = await productProvider.addProduct(product);
          if (ok) {
            dashboardProvider.loadDashboardMetrics();
          } else if (productProvider.errorMessage != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(productProvider.errorMessage!), backgroundColor: AppColors.error),
            );
          }
          return ok;
        },
      ),
    );
  }

  void _openEditProductDialog(Product product) async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    productProvider.clearError();

    await showDialog<bool>(
      context: context,
      builder: (context) => ProductDialog(
        product: product,
        onSave: (updatedProduct) async {
          final ok = await productProvider.updateProduct(updatedProduct);
          if (ok) {
            dashboardProvider.loadDashboardMetrics();
          } else if (productProvider.errorMessage != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(productProvider.errorMessage!), backgroundColor: AppColors.error),
            );
          }
          return ok;
        },
      ),
    );
  }

  void _confirmDeleteProduct(Product product) async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline, color: AppColors.error, size: 24),
            const SizedBox(width: 10),
            Text('Delete Product', style: AppTheme.titleStyle(size: 18)),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${product.name}" and all of its size/color stock variants?\nThis action cannot be undone.',
          style: AppTheme.subtitleStyle(size: 14),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: AppTheme.dangerButtonStyle(),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await productProvider.deleteProduct(product.id);
      if (mounted) {
        if (success) {
          dashboardProvider.loadDashboardMetrics();
          messenger.showSnackBar(
            SnackBar(
              content: Text('Product "${product.name}" deleted successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        } else if (productProvider.errorMessage != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(productProvider.errorMessage!), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final isAdmin = authProvider.isAdmin;

    final currencyFormat = NumberFormat.currency(symbol: '${dashboard.currency} ', decimalDigits: 2);
    final categoryNames = ['All', ...categoryProvider.categories.map((c) => c.name)];
    final genders = ['All', ...FashionDefaults.departments];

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
                    Text('Products & Garment Catalog', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text(
                      'Manage clothing photos, SKUs, retail pricing, and per-size / per-color stock',
                      style: AppTheme.subtitleStyle(),
                    ),
                  ],
                ),
                if (isAdmin)
                  ElevatedButton.icon(
                    onPressed: _openAddProductDialog,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('ADD PRODUCT'),
                    style: AppTheme.primaryButtonStyle(),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // Search & Filter Bar
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => productProvider.setSearchQuery(val),
                    decoration: AppTheme.inputDecoration(
                      hint: 'Search product name, SKU, barcode, size, color...',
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
                      value: categoryNames.contains(productProvider.selectedCategory)
                          ? productProvider.selectedCategory
                          : 'All',
                      items: categoryNames.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat == 'All' ? 'All Categories' : cat, style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) productProvider.setSelectedCategory(val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: AppTheme.cardDecoration(color: AppColors.cardWhite, radius: 10, elevated: false),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: genders.contains(productProvider.selectedGender) ? productProvider.selectedGender : 'All',
                      items: genders.map((g) {
                        return DropdownMenuItem<String>(
                          value: g,
                          child: Text(g == 'All' ? 'All Departments' : "$g's", style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) productProvider.setSelectedGender(val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('Active Only'),
                  selected: productProvider.showOnlyActive,
                  onSelected: (val) => productProvider.setShowOnlyActive(val),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Data Table Card
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                child: productProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : productProvider.products.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.checkroom_outlined, size: 48, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                Text('No Products Found', style: AppTheme.titleStyle(size: 16)),
                              ],
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SingleChildScrollView(
                              child: SizedBox(
                                width: double.infinity,
                                child: DataTable(
                                  dataRowMinHeight: 62,
                                  dataRowMaxHeight: 72,
                                  columns: [
                                    const DataColumn(label: Text('GARMENT / ITEM')),
                                    const DataColumn(label: Text('SKU / BARCODE')),
                                    const DataColumn(label: Text('DEPT / CATEGORY')),
                                    const DataColumn(label: Text('SIZES & COLORS')),
                                    const DataColumn(label: Text('RETAIL PRICE')),
                                    const DataColumn(label: Text('TOTAL STOCK')),
                                    const DataColumn(label: Text('STATUS')),
                                    if (isAdmin) const DataColumn(label: Text('ACTIONS')),
                                  ],
                                  rows: productProvider.products.map((p) {
                                    final totalStock = p.effectiveStock;
                                    final sizesText = p.availableSizes.isEmpty ? 'Standard' : p.availableSizes.join(', ');
                                    final colorsText = p.availableColors.isEmpty ? '—' : p.availableColors.join(', ');

                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Row(
                                            children: [
                                              ProductImageWidget(
                                                imagePath: p.imagePath,
                                                category: p.category,
                                                width: 44,
                                                height: 44,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              const SizedBox(width: 12),
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Text(p.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                                  if (p.brand != null)
                                                    Text(p.brand!, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(p.sku ?? '—', style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
                                              if (p.barcode != null)
                                                Text(p.barcode!, style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 10)),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(p.category, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                              Text(p.gender ?? 'Unisex', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                                            ],
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 170,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Text(sizesText, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                                Text(
                                                  p.hasVariants ? '${p.variants.length} combinations • $colorsText' : colorsText,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(currencyFormat.format(p.price), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                        ),
                                        DataCell(
                                          Text(
                                            '$totalStock',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w700,
                                              color: totalStock <= 0
                                                  ? AppColors.error
                                                  : totalStock <= p.lowStockThreshold
                                                      ? AppColors.warning
                                                      : AppColors.success,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: p.isActive ? AppColors.successSoft : AppColors.surfaceMuted,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: p.isActive ? AppColors.successBorder : AppColors.border),
                                            ),
                                            child: Text(
                                              p.isActive ? 'Active' : 'Inactive',
                                              style: GoogleFonts.inter(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: p.isActive ? AppColors.success : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (isAdmin)
                                          DataCell(
                                            Row(
                                              children: [
                                                IconButton(
                                                  icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primaryBright),
                                                  tooltip: 'Edit Product',
                                                  onPressed: () => _openEditProductDialog(p),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                                  tooltip: 'Delete Product',
                                                  onPressed: () => _confirmDeleteProduct(p),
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
