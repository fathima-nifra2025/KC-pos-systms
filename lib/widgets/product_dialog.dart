import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../database/db_helper.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/store_attributes.dart';
import '../providers/category_provider.dart';
import '../providers/supplier_provider.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import 'product_image.dart';

class _EditableVariantRow {
  final String id;
  final String size;
  final String color;
  final String colorHex;
  final TextEditingController stockCtrl;
  final TextEditingController skuCtrl;
  final TextEditingController barcodeCtrl;

  _EditableVariantRow({
    required this.id,
    required this.size,
    required this.color,
    required this.colorHex,
    required int stock,
    required String sku,
    required String barcode,
  })  : stockCtrl = TextEditingController(text: stock.toString()),
        skuCtrl = TextEditingController(text: sku),
        barcodeCtrl = TextEditingController(text: barcode);

  void dispose() {
    stockCtrl.dispose();
    skuCtrl.dispose();
    barcodeCtrl.dispose();
  }
}

class ProductDialog extends StatefulWidget {
  final Product? product;
  final Future<bool> Function(Product product) onSave;

  const ProductDialog({
    super.key,
    this.product,
    required this.onSave,
  });

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _skuController;
  late TextEditingController _brandController;
  late TextEditingController _sizeController;
  late TextEditingController _colorController;
  late TextEditingController _materialController;
  late TextEditingController _barcodeController;
  late TextEditingController _costController;
  late TextEditingController _priceController;
  late TextEditingController _discountController;
  late TextEditingController _stockController;
  late TextEditingController _thresholdController;
  late TextEditingController _descriptionController;

  String? _selectedCategory;
  String _selectedGender = 'Women';
  String? _selectedSupplierId;
  bool _isActive = true;
  String? _imagePath;

  bool _useVariantMatrix = true;
  final Set<String> _selectedSizes = {};
  final Set<String> _selectedColors = {};
  final List<_EditableVariantRow> _variantRows = [];

  bool _isSaving = false;
  String? _inlineError;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _brandController = TextEditingController(text: p?.brand ?? '');
    _sizeController = TextEditingController(text: p?.size ?? '');
    _colorController = TextEditingController(text: p?.color ?? '');
    _materialController = TextEditingController(text: p?.material ?? '');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _costController = TextEditingController(text: p != null ? p.cost.toStringAsFixed(2) : '');
    _priceController = TextEditingController(text: p != null ? p.price.toStringAsFixed(2) : '');
    _discountController = TextEditingController(text: p != null ? p.discount.toStringAsFixed(2) : '0.00');
    _stockController = TextEditingController(text: p != null ? p.stockQuantity.toString() : '0');
    _thresholdController = TextEditingController(text: p != null ? p.lowStockThreshold.toString() : '5');
    _descriptionController = TextEditingController(text: p?.description ?? '');

    _selectedCategory = p?.category;
    _selectedGender = p?.gender ?? 'Women';
    _selectedSupplierId = p?.supplierId;
    _isActive = p?.isActive ?? true;
    _imagePath = p?.imagePath;

    if (p != null) {
      if (p.variants.isNotEmpty) {
        _useVariantMatrix = true;
        for (final v in p.variants) {
          _selectedSizes.add(v.size);
          _selectedColors.add(v.color);
          _variantRows.add(
            _EditableVariantRow(
              id: v.id,
              size: v.size,
              color: v.color,
              colorHex: v.colorHex ?? FashionDefaults.resolveColorHex(v.color),
              stock: v.stockQuantity,
              sku: v.sku ?? '',
              barcode: v.barcode ?? '',
            ),
          );
        }
      } else {
        _useVariantMatrix = false;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
      Provider.of<SupplierProvider>(context, listen: false).loadSuppliers();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _brandController.dispose();
    _sizeController.dispose();
    _colorController.dispose();
    _materialController.dispose();
    _barcodeController.dispose();
    _costController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    _descriptionController.dispose();
    for (final row in _variantRows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final files = await FilePickerPlatform.instance.pickFiles(type: FileType.image);
      if (files.isNotEmpty && files.first.path != null) {
        final storedPath = await FashionAssets.saveUploadedImageLocally(files.first.path!);
        if (mounted) {
          setState(() => _imagePath = storedPath);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  void _pickPresetImage() async {
    final chosen = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Choose Studio Product Image', style: AppTheme.titleStyle(size: 17)),
        content: SizedBox(
          width: 580,
          height: 420,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemCount: FashionAssets.presets.length,
            itemBuilder: (context, index) {
              final preset = FashionAssets.presets[index];
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Navigator.pop(ctx, preset.assetUri),
                child: Container(
                  decoration: AppTheme.cardDecoration(color: AppColors.canvas, radius: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ProductImageWidget(
                          imagePath: preset.assetUri,
                          category: preset.category,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          preset.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _imagePath = chosen);
    }
  }

  void _generateBarcode() {
    final code = '${DateTime.now().millisecondsSinceEpoch}'.substring(3);
    setState(() => _barcodeController.text = code);
  }

  void _generateSku() {
    final catCode = (_selectedCategory ?? 'GEN').padRight(3).substring(0, 3).toUpperCase();
    final genderCode = _selectedGender.substring(0, 1).toUpperCase();
    final rand = '${DateTime.now().millisecondsSinceEpoch}'.substring(8);
    setState(() => _skuController.text = '$catCode-$genderCode$rand');
  }

  void _syncVariantMatrix(List<FashionColor> allColors) {
    if (_selectedSizes.isEmpty || _selectedColors.isEmpty) {
      setState(() {
        _inlineError = 'Select at least one Size and one Color to generate combinations.';
      });
      return;
    }

    setState(() => _inlineError = null);

    final baseSku = _skuController.text.trim().isNotEmpty
        ? _skuController.text.trim()
        : (_selectedCategory ?? 'KC').padRight(3).substring(0, 3).toUpperCase();
    final existingByKey = {
      for (final r in _variantRows) '${r.size}__${r.color}': r,
    };

    final nextRows = <_EditableVariantRow>[];
    var seq = 1;
    for (final size in _selectedSizes) {
      for (final color in _selectedColors) {
        final key = '${size}__$color';
        if (existingByKey.containsKey(key)) {
          nextRows.add(existingByKey[key]!);
          existingByKey.remove(key);
        } else {
          final colorObj = allColors.where((c) => c.name == color).firstOrNull;
          final hex = colorObj?.hexCode ?? FashionDefaults.resolveColorHex(color);
          final colorCode = color.replaceAll(' ', '').padRight(3).substring(0, 3).toUpperCase();
          final barcodeSeed = '${DateTime.now().millisecondsSinceEpoch}'.substring(4);
          nextRows.add(
            _EditableVariantRow(
              id: DBHelper.generateId('var'),
              size: size,
              color: color,
              colorHex: hex,
              stock: 5,
              sku: '$baseSku-$size-$colorCode',
              barcode: '$barcodeSeed$seq',
            ),
          );
          seq++;
        }
      }
    }

    for (final leftover in existingByKey.values) {
      leftover.dispose();
    }

    setState(() {
      _variantRows
        ..clear()
        ..addAll(nextRows);
    });
  }

  void _handleSave() async {
    setState(() => _inlineError = null);

    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      setState(() => _inlineError = 'Please select a Category');
      return;
    }

    if (_useVariantMatrix && _variantRows.isEmpty) {
      setState(() => _inlineError = 'Generate at least 1 Size & Color stock row, or switch to Single Item mode.');
      return;
    }

    setState(() => _isSaving = true);

    final now = DateTime.now().toIso8601String();
    final productId = _isEditing ? widget.product!.id : DBHelper.generateId('prod');
    final cost = double.tryParse(_costController.text.trim()) ?? 0.0;
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final discount = double.tryParse(_discountController.text.trim()) ?? 0.0;
    final threshold = int.tryParse(_thresholdController.text.trim()) ?? 5;

    final variants = _useVariantMatrix
        ? _variantRows.map((r) {
            final qty = int.tryParse(r.stockCtrl.text.trim()) ?? 0;
            return ProductVariant(
              id: r.id,
              productId: productId,
              size: r.size,
              color: r.color,
              colorHex: r.colorHex,
              sku: r.skuCtrl.text.trim().isEmpty ? null : r.skuCtrl.text.trim(),
              barcode: r.barcodeCtrl.text.trim().isEmpty ? null : r.barcodeCtrl.text.trim(),
              stockQuantity: qty < 0 ? 0 : qty,
              lowStockThreshold: threshold,
              createdAt: now,
              updatedAt: now,
            );
          }).toList()
        : const <ProductVariant>[];

    final stock = _useVariantMatrix
        ? variants.fold<int>(0, (s, v) => s + v.stockQuantity)
        : (int.tryParse(_stockController.text.trim()) ?? 0);

    final product = Product(
      id: productId,
      name: _nameController.text.trim(),
      category: _selectedCategory!,
      brand: _brandController.text.trim().isEmpty ? null : _brandController.text.trim(),
      size: _useVariantMatrix
          ? variants.map((v) => v.size).toSet().join(', ')
          : (_sizeController.text.trim().isEmpty ? null : _sizeController.text.trim()),
      color: _useVariantMatrix
          ? variants.map((v) => v.color).toSet().join(', ')
          : (_colorController.text.trim().isEmpty ? null : _colorController.text.trim()),
      material: _materialController.text.trim().isEmpty ? null : _materialController.text.trim(),
      price: price,
      cost: cost,
      discount: discount,
      stockQuantity: stock,
      lowStockThreshold: threshold,
      barcode: _barcodeController.text.trim().isEmpty ? null : _barcodeController.text.trim(),
      sku: _skuController.text.trim().isEmpty ? null : _skuController.text.trim(),
      gender: _selectedGender,
      supplierId: _selectedSupplierId,
      isActive: _isActive,
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      imagePath: _imagePath,
      createdAt: widget.product?.createdAt ?? now,
      updatedAt: now,
      variants: variants,
    );

    final navigator = Navigator.of(context);
    final success = await widget.onSave(product);

    if (mounted) {
      if (success) {
        navigator.pop(true);
      } else {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final supplierProvider = Provider.of<SupplierProvider>(context);

    final categories = categoryProvider.categories.map((c) => c.name).toList();
    final sizes = categoryProvider.sizes.isNotEmpty
        ? categoryProvider.sizes.map((s) => s.name).toList()
        : FashionDefaults.standardSizes;
    final colors = categoryProvider.colors;
    final suppliers = supplierProvider.suppliers;

    if (_selectedCategory == null && categories.isNotEmpty) {
      _selectedCategory = categories.first;
    }

    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 820),
        padding: const EdgeInsets.all(26.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _isEditing ? Icons.edit_note : Icons.add_business,
                        color: AppColors.primaryBright,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _isEditing ? 'Edit Clothing Product' : 'Add New Clothing Product',
                      style: AppTheme.titleStyle(size: 19),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_inlineError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.errorBorder),
                ),
                child: Text(
                  _inlineError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),

            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Image & Status Row
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppTheme.cardDecoration(color: AppColors.canvas, elevated: false),
                        child: Row(
                          children: [
                            ProductImageWidget(
                              imagePath: _imagePath,
                              category: _selectedCategory ?? 'Shirts',
                              width: 76,
                              height: 76,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            const SizedBox(width: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _pickImage,
                                  icon: const Icon(Icons.upload_file, size: 16),
                                  label: const Text('Upload Photo'),
                                  style: AppTheme.outlineButtonStyle(),
                                ),
                                ElevatedButton.icon(
                                  onPressed: _pickPresetImage,
                                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                                  label: const Text('Fashion Presets'),
                                  style: AppTheme.accentButtonStyle(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  ),
                                ),
                                if (_imagePath != null)
                                  TextButton(
                                    onPressed: () => setState(() => _imagePath = null),
                                    child: const Text('Remove', style: TextStyle(color: AppColors.error)),
                                  ),
                              ],
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Text('Active', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                Switch(
                                  value: _isActive,
                                  onChanged: (v) => setState(() => _isActive = v),
                                  activeThumbColor: AppColors.success,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Name & Supplier
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _nameController,
                              decoration: AppTheme.inputDecoration(
                                label: 'Product Name *',
                                hint: 'e.g. Pure Linen Tailored Shirt',
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter a product name' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String?>(
                              initialValue: suppliers.any((s) => s.id == _selectedSupplierId) ? _selectedSupplierId : null,
                              decoration: AppTheme.inputDecoration(label: 'Supplier (Optional)'),
                              items: [
                                const DropdownMenuItem<String?>(value: null, child: Text('None / Direct')),
                                ...suppliers.map((s) => DropdownMenuItem<String?>(
                                      value: s.id,
                                      child: Text(s.supplierName, overflow: TextOverflow.ellipsis),
                                    )),
                              ],
                              onChanged: (v) => setState(() => _selectedSupplierId = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Category, Department, Brand, Material
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: categories.contains(_selectedCategory) ? _selectedCategory : null,
                              decoration: AppTheme.inputDecoration(label: 'Category *'),
                              items: categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                              onChanged: (v) => setState(() => _selectedCategory = v),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: FashionDefaults.departments.contains(_selectedGender) ? _selectedGender : 'Women',
                              decoration: AppTheme.inputDecoration(label: 'Department (Men/Women/Kids) *'),
                              items: FashionDefaults.departments.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                              onChanged: (v) => setState(() => _selectedGender = v ?? 'Women'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _brandController,
                              decoration: AppTheme.inputDecoration(label: 'Brand', hint: 'e.g. KC Exclusive'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _materialController,
                              decoration: AppTheme.inputDecoration(label: 'Fabric', hint: 'e.g. Cotton'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // SKU, Barcode, Cost, Price, Discount, Low Stock
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _skuController,
                              decoration: AppTheme.inputDecoration(
                                label: 'Base SKU',
                                hint: 'e.g. SHT-M01',
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.auto_fix_high, size: 17, color: AppColors.primaryBright),
                                  tooltip: 'Generate SKU',
                                  onPressed: _generateSku,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _barcodeController,
                              decoration: AppTheme.inputDecoration(
                                label: 'Base Barcode',
                                hint: 'Scan or generate',
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.qr_code, size: 17, color: AppColors.primaryBright),
                                  tooltip: 'Generate Barcode',
                                  onPressed: _generateBarcode,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _costController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: AppTheme.inputDecoration(label: 'Cost Price *', hint: '0.00'),
                              validator: (v) => (v == null || double.tryParse(v.trim()) == null) ? 'Invalid' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: AppTheme.inputDecoration(label: 'Selling Price *', hint: '0.00'),
                              validator: (v) => (v == null || double.tryParse(v.trim()) == null) ? 'Invalid' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _discountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: AppTheme.inputDecoration(label: 'Default Disc', hint: '0.00'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _thresholdController,
                              keyboardType: TextInputType.number,
                              decoration: AppTheme.inputDecoration(label: 'Low Alert', hint: '5'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Stock Mode Selector: Size x Color Matrix vs Single Item
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppTheme.cardDecoration(color: AppColors.canvas, elevated: false),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.grid_view_rounded, size: 18, color: AppColors.primaryBright),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Size & Color Stock Tracking',
                                      style: AppTheme.titleStyle(size: 14),
                                    ),
                                  ],
                                ),
                                SegmentedButton<bool>(
                                  segments: const [
                                    ButtonSegment(value: true, label: Text('Size × Color Matrix')),
                                    ButtonSegment(value: false, label: Text('Single Stock')),
                                  ],
                                  selected: {_useVariantMatrix},
                                  onSelectionChanged: (val) => setState(() => _useVariantMatrix = val.first),
                                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            if (!_useVariantMatrix)
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _sizeController,
                                      decoration: AppTheme.inputDecoration(label: 'Size', hint: 'XS, S, M, L, XL, XXL'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _colorController,
                                      decoration: AppTheme.inputDecoration(label: 'Color', hint: 'e.g. Navy Blue'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _stockController,
                                      keyboardType: TextInputType.number,
                                      decoration: AppTheme.inputDecoration(label: 'Stock Quantity *', hint: '0'),
                                      validator: (v) => (!_useVariantMatrix && (v == null || int.tryParse(v.trim()) == null))
                                          ? 'Required'
                                          : null,
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              Text(
                                '1. Choose Sizes (XS, S, M, L, XL, XXL)',
                                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: sizes.map((sz) {
                                  final sel = _selectedSizes.contains(sz);
                                  return FilterChip(
                                    label: Text(sz),
                                    selected: sel,
                                    onSelected: (v) {
                                      setState(() {
                                        if (v) {
                                          _selectedSizes.add(sz);
                                        } else {
                                          _selectedSizes.remove(sz);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),

                              Text(
                                '2. Choose Colors',
                                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: colors.map((col) {
                                  final sel = _selectedColors.contains(col.name);
                                  final dotColor = FashionAssets.parseHexColor(col.hexCode);
                                  return FilterChip(
                                    avatar: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.borderStrong, width: 0.7),
                                      ),
                                    ),
                                    label: Text(col.name),
                                    selected: sel,
                                    onSelected: (v) {
                                      setState(() {
                                        if (v) {
                                          _selectedColors.add(col.name);
                                        } else {
                                          _selectedColors.remove(col.name);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),

                              Align(
                                alignment: Alignment.centerLeft,
                                child: ElevatedButton.icon(
                                  onPressed: () => _syncVariantMatrix(colors),
                                  icon: const Icon(Icons.auto_awesome, size: 16),
                                  label: Text(_variantRows.isEmpty ? 'Generate Size × Color Combinations' : 'Sync Combinations'),
                                  style: AppTheme.accentButtonStyle(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  ),
                                ),
                              ),

                              if (_variantRows.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.cardWhite,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        child: Row(
                                          children: [
                                            Expanded(flex: 2, child: Text('SIZE / COLOR', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                                            Expanded(flex: 2, child: Text('SKU', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                                            Expanded(flex: 2, child: Text('BARCODE', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                                            Expanded(flex: 1, child: Text('STOCK', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                                            const SizedBox(width: 32),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 1, color: AppColors.border),
                                      ..._variantRows.asMap().entries.map((entry) {
                                        final idx = entry.key;
                                        final row = entry.value;
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: AppColors.sidebar,
                                                        borderRadius: BorderRadius.circular(5),
                                                      ),
                                                      child: Text(row.size, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      width: 12,
                                                      height: 12,
                                                      decoration: BoxDecoration(
                                                        color: FashionAssets.parseHexColor(row.colorHex),
                                                        shape: BoxShape.circle,
                                                        border: Border.all(color: AppColors.borderStrong),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(row.color, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 2,
                                                child: TextField(
                                                  controller: row.skuCtrl,
                                                  style: const TextStyle(fontSize: 12),
                                                  decoration: AppTheme.inputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 2,
                                                child: TextField(
                                                  controller: row.barcodeCtrl,
                                                  style: const TextStyle(fontSize: 12),
                                                  decoration: AppTheme.inputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 1,
                                                child: TextField(
                                                  controller: row.stockCtrl,
                                                  keyboardType: TextInputType.number,
                                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                                  decoration: AppTheme.inputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                                                onPressed: () {
                                                  setState(() {
                                                    _variantRows[idx].dispose();
                                                    _variantRows.removeAt(idx);
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: AppTheme.inputDecoration(
                          label: 'Description & Styling Notes',
                          hint: 'Fabric care, fit details, season notes...',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _handleSave,
                  icon: _isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, size: 18),
                  label: Text(_isEditing ? 'Save Changes' : 'Create Product'),
                  style: AppTheme.primaryButtonStyle(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
