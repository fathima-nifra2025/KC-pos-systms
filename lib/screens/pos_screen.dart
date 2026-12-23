import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/sale.dart';
import '../models/store_attributes.dart';
import '../providers/category_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/pos_provider.dart';
import '../providers/product_provider.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import '../widgets/customer_select_dialog.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/pos_product_card.dart';
import '../widgets/product_image.dart';
import '../widgets/receipt_preview_dialog.dart';
import '../widgets/variant_picker_dialog.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _selectedDepartment = 'All';
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
      Provider.of<PosProvider>(context, listen: false).loadDefaultTaxRate();
      _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleProductTap(Product product) async {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    if (product.variants.isNotEmpty) {
      final result = await showDialog<({ProductVariant variant, int quantity})?>(
        context: context,
        builder: (_) => VariantPickerDialog(
          product: product,
          currency: Provider.of<DashboardProvider>(context, listen: false).currency,
        ),
      );
      if (result != null && mounted) {
        final added = pos.addToCart(product, variant: result.variant, quantity: result.quantity);
        if (!added && pos.errorMessage != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(pos.errorMessage!), backgroundColor: AppColors.error),
          );
        }
      }
    } else {
      final added = pos.addToCart(product);
      if (!added && pos.errorMessage != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(pos.errorMessage!), backgroundColor: AppColors.error),
        );
      }
    }
    _searchFocusNode.requestFocus();
  }

  void _handleBarcodeSubmitted(String code) async {
    if (code.trim().isEmpty) return;
    final pos = Provider.of<PosProvider>(context, listen: false);
    final products = Provider.of<ProductProvider>(context, listen: false).allRawProducts;
    final messenger = ScaffoldMessenger.of(context);

    final match = pos.matchBarcodeOrSku(code, products);
    if (match != null && match.variant == null && match.product.variants.length > 1) {
      // Parent product barcode scanned -> open Size & Color Variant Picker
      _searchController.clear();
      setState(() {});
      await _handleProductTap(match.product);
      return;
    }

    final added = await pos.scanBarcodeOrSku(code, products);
    if (added) {
      _searchController.clear();
      setState(() {});
      _searchFocusNode.requestFocus();
    } else if (mounted && pos.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(pos.errorMessage!),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openCustomerSelect() async {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final selected = await showDialog<Customer?>(
      context: context,
      builder: (_) => CustomerSelectDialog(currentCustomer: pos.selectedCustomer),
    );
    pos.setCustomer(selected);
  }

  void _openOrderDiscountDialog() async {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final currency = Provider.of<DashboardProvider>(context, listen: false).currency;
    final controller = TextEditingController(
      text: pos.orderDiscount > 0 ? pos.orderDiscount.toStringAsFixed(2) : '',
    );
    bool isPercent = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.cardWhite,
          title: Text('Apply Order Discount', style: AppTheme.titleStyle(size: 17)),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text('Fixed ($currency)')),
                    const ButtonSegment(value: true, label: Text('Percentage (%)')),
                  ],
                  selected: {isPercent},
                  onSelectionChanged: (s) => setModalState(() => isPercent = s.first),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: AppTheme.inputDecoration(
                    label: isPercent ? 'Discount Percentage (%)' : 'Discount Amount ($currency)',
                    hint: isPercent ? 'e.g. 10' : 'e.g. 500.00',
                  ),
                ),
                if (isPercent) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [5, 10, 15, 20, 25].map((pct) {
                      return ActionChip(
                        label: Text('$pct%'),
                        onPressed: () {
                          controller.text = '$pct';
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                pos.setOrderDiscount(0);
                Navigator.pop(ctx);
              },
              child: const Text('Remove Discount'),
            ),
            ElevatedButton(
              onPressed: () {
                final val = double.tryParse(controller.text.trim()) ?? 0.0;
                if (isPercent) {
                  pos.applyOrderDiscountPercent(val);
                } else {
                  pos.setOrderDiscount(val);
                }
                Navigator.pop(ctx);
              },
              style: AppTheme.accentButtonStyle(),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  void _openItemDiscountDialog(CartItem item) async {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final currency = Provider.of<DashboardProvider>(context, listen: false).currency;
    final ctrl = TextEditingController(text: item.discount > 0 ? item.discount.toStringAsFixed(2) : '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Item Discount — ${item.product.name}', style: AppTheme.titleStyle(size: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: AppTheme.inputDecoration(
            label: 'Line Discount ($currency)',
            hint: '0.00',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.trim()) ?? 0.0;
              pos.setItemDiscount(item.key, val);
              Navigator.pop(ctx);
            },
            style: AppTheme.accentButtonStyle(),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  void _openPaymentDialog() async {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    if (pos.cart.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Cart is empty. Add products first.'), backgroundColor: AppColors.error),
      );
      return;
    }

    final sale = await showDialog<Sale?>(
      context: context,
      builder: (_) => PaymentDialog(currency: dashboard.currency),
    );

    if (sale != null && mounted) {
      productProvider.loadProducts();
      dashboard.loadDashboardMetrics();

      showDialog(
        context: context,
        builder: (_) => ReceiptPreviewDialog(
          sale: sale,
          currency: dashboard.currency,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final pos = Provider.of<PosProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final currency = dashboard.currency;

    final q = _searchController.text.trim().toLowerCase();
    final products = productProvider.allRawProducts.where((p) {
      if (!p.isActive) return false;
      final matchesDept = _selectedDepartment == 'All' ||
          (p.gender?.toLowerCase() == _selectedDepartment.toLowerCase());
      final matchesCat = _selectedCategory == 'All' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          (p.brand?.toLowerCase().contains(q) ?? false) ||
          (p.barcode?.toLowerCase().contains(q) ?? false) ||
          (p.sku?.toLowerCase().contains(q) ?? false) ||
          p.variants.any(
            (v) =>
                (v.barcode?.toLowerCase().contains(q) ?? false) ||
                (v.sku?.toLowerCase().contains(q) ?? false) ||
                v.size.toLowerCase() == q ||
                v.color.toLowerCase().contains(q),
          );
      return matchesDept && matchesCat && matchesQuery;
    }).toList();

    final categories = ['All', ...categoryProvider.categories.where((c) => c.isActive).map((c) => c.name)];
    final departments = ['All', ...FashionDefaults.departments];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cartWidth = constraints.maxWidth > 1300 ? 440.0 : 390.0;
          return Row(
            children: [
              // LEFT PANEL: Search, Department & Category Filters, Product Grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Header & Barcode Scanner Bar
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onSubmitted: _handleBarcodeSubmitted,
                              onChanged: (_) => setState(() {}),
                              style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
                              decoration: AppTheme.inputDecoration(
                                hint: 'Scan barcode, variant SKU, or search clothing item...',
                                prefixIcon: const Icon(Icons.qr_code_scanner, color: AppColors.primaryBright),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, color: AppColors.textMuted, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                          _searchFocusNode.requestFocus();
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Tooltip(
                            message: 'Focus Barcode Scanner',
                            child: ElevatedButton.icon(
                              onPressed: () => _searchFocusNode.requestFocus(),
                              icon: const Icon(Icons.barcode_reader, size: 19),
                              label: const Text('Scan'),
                              style: AppTheme.primaryButtonStyle(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Men's / Women's / Kids' Department Pills
                      Row(
                        children: [
                          Text(
                            'Department:',
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: departments.map((dept) {
                                  final isSelected = _selectedDepartment == dept;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(dept == 'All' ? 'All Collections' : "$dept's"),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        if (selected) setState(() => _selectedDepartment = dept);
                                      },
                                      selectedColor: AppColors.sidebar,
                                      backgroundColor: AppColors.cardWhite,
                                      labelStyle: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected ? Colors.white : AppColors.textSecondary,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Category Filter Chips
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final isSelected = _selectedCategory == cat;
                            return ChoiceChip(
                              label: Text(cat),
                              selected: isSelected,
                              onSelected: (selected) {
                                if (selected) setState(() => _selectedCategory = cat);
                              },
                              selectedColor: AppColors.primaryBright,
                              backgroundColor: AppColors.cardWhite,
                              labelStyle: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? Colors.white : AppColors.textSecondary,
                              ),
                              side: BorderSide(
                                color: isSelected ? AppColors.primaryBright : AppColors.border,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Product Grid
                      Expanded(
                        child: productProvider.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : products.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.checkroom_outlined, size: 50, color: AppColors.textMuted),
                                        const SizedBox(height: 12),
                                        Text(
                                          productProvider.allRawProducts.isEmpty
                                              ? 'No products in catalog yet'
                                              : 'No matching clothing items found',
                                          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
                                        ),
                                        if (productProvider.allRawProducts.isEmpty) ...[
                                          const SizedBox(height: 12),
                                          ElevatedButton.icon(
                                            onPressed: () async {
                                              await dashboard.seedDemoCatalog();
                                              if (mounted) {
                                                await productProvider.loadProducts();
                                                await categoryProvider.loadCategories();
                                              }
                                            },
                                            icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                                            label: const Text('Load Demo Fashion Collection'),
                                            style: AppTheme.accentButtonStyle(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  )
                                : GridView.builder(
                                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 200,
                                      mainAxisExtent: 240,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                    ),
                                    itemCount: products.length,
                                    itemBuilder: (context, index) {
                                      final prod = products[index];
                                      return PosProductCard(
                                        product: prod,
                                        currency: currency,
                                        onAddToCart: () => _handleProductTap(prod),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),

              // RIGHT PANEL: Shopping Cart & Billing Summary
              Container(
                width: cartWidth,
                decoration: const BoxDecoration(
                  color: AppColors.cardWhite,
                  border: Border(left: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cart Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: const BoxDecoration(
                        color: AppColors.cardWhite,
                        border: Border(bottom: BorderSide(color: AppColors.border)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.shopping_bag_outlined, color: AppColors.sidebar, size: 21),
                              const SizedBox(width: 8),
                              Text('Current Order', style: AppTheme.titleStyle(size: 16)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.sidebar,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${pos.totalItemCount}',
                                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          if (pos.cart.isNotEmpty)
                            TextButton.icon(
                              onPressed: pos.clearCart,
                              icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppColors.error),
                              label: Text('Clear', style: GoogleFonts.inter(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),

                    // Customer Selector Strip
                    InkWell(
                      onTap: _openCustomerSelect,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        color: AppColors.canvas,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: pos.selectedCustomer != null ? AppColors.primaryBright : AppColors.borderStrong,
                              child: Icon(
                                pos.selectedCustomer != null ? Icons.person : Icons.person_outline,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pos.selectedCustomer?.name ?? 'Walk-in Customer (Guest)',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (pos.selectedCustomer?.phone != null)
                                    Text(
                                      pos.selectedCustomer!.phone!,
                                      style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),

                    // Cart Line Items
                    Expanded(
                      child: pos.cart.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.shopping_bag_outlined, size: 48, color: AppColors.textMuted),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Shopping bag is empty',
                                    style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Click items to choose Size/Color or scan a barcode',
                                    style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 11),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              itemCount: pos.cart.length,
                              separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                              itemBuilder: (context, index) {
                                final item = pos.cart[index];
                                final swatch = FashionAssets.parseHexColor(item.colorHex);
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      ProductImageWidget(
                                        imagePath: item.product.imagePath,
                                        category: item.product.category,
                                        width: 42,
                                        height: 42,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.product.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                if (item.size != null || item.color != null) ...[
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    margin: const EdgeInsets.only(right: 4),
                                                    decoration: BoxDecoration(
                                                      color: swatch,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(color: AppColors.borderStrong, width: 0.6),
                                                    ),
                                                  ),
                                                  Flexible(
                                                    child: Text(
                                                      [item.size, item.color].whereType<String>().join(' • '),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Text(
                                                  '@ ${item.unitPrice.toStringAsFixed(0)}',
                                                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                                                ),
                                              ],
                                            ),
                                            if (item.discount > 0)
                                              Text(
                                                'Disc: -$currency ${item.discount.toStringAsFixed(2)}',
                                                style: GoogleFonts.inter(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.w600),
                                              ),
                                          ],
                                        ),
                                      ),
                                      // Qty stepper
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            onPressed: () => pos.updateQuantity(item.key, item.quantity - 1),
                                            icon: const Icon(Icons.remove_circle_outline, size: 17, color: AppColors.textSecondary),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.canvas,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: AppColors.border),
                                            ),
                                            child: Text(
                                              '${item.quantity}',
                                              style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 12),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => pos.updateQuantity(item.key, item.quantity + 1),
                                            icon: const Icon(Icons.add_circle_outline, size: 17, color: AppColors.primaryBright),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 4),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '$currency ${item.subtotal.toStringAsFixed(0)}',
                                            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                          ),
                                          InkWell(
                                            onTap: () => _openItemDiscountDialog(item),
                                            child: Text(
                                              item.discount > 0 ? 'Edit Disc' : '+ Disc',
                                              style: GoogleFonts.inter(fontSize: 10, color: AppColors.primaryBright, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ),
                                      IconButton(
                                        onPressed: () => pos.removeFromCart(item.key),
                                        icon: const Icon(Icons.close, size: 15, color: AppColors.textMuted),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),

                    // Totals & Checkout Footer
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: AppColors.canvas,
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Subtotal', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
                              Text('$currency ${pos.subtotal.toStringAsFixed(2)}', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: pos.cart.isEmpty ? null : _openOrderDiscountDialog,
                                child: Row(
                                  children: [
                                    const Icon(Icons.local_offer_outlined, size: 14, color: AppColors.primaryBright),
                                    const SizedBox(width: 4),
                                    Text(
                                      pos.orderDiscount > 0 ? 'Order Discount (Edit)' : 'Add Order Discount',
                                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.primaryBright, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                pos.orderDiscount > 0 ? '-$currency ${pos.orderDiscount.toStringAsFixed(2)}' : '$currency 0.00',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: pos.orderDiscount > 0 ? AppColors.error : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          if (pos.taxRate > 0) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Tax (${pos.taxRate.toStringAsFixed(1)}%)', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
                                Text('$currency ${pos.taxAmount.toStringAsFixed(2)}', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Divider(color: AppColors.border),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('TOTAL', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                              Text(
                                '$currency ${pos.grandTotal.toStringAsFixed(2)}',
                                style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.success),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: pos.cart.isEmpty ? null : _openPaymentDialog,
                            icon: const Icon(Icons.check_circle_outline, size: 20),
                            label: Text(
                              'PAY / CHECKOUT (${pos.totalItemCount} ITEMS)',
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.7),
                            ),
                            style: AppTheme.successButtonStyle(padding: const EdgeInsets.symmetric(vertical: 16)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
