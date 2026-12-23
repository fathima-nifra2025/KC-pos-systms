import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/store_attributes.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import 'product_image.dart';

class VariantPickerDialog extends StatefulWidget {
  final Product product;
  final String currency;

  const VariantPickerDialog({
    super.key,
    required this.product,
    this.currency = 'LKR',
  });

  @override
  State<VariantPickerDialog> createState() => _VariantPickerDialogState();
}

class _VariantPickerDialogState extends State<VariantPickerDialog> {
  ProductVariant? _selectedVariant;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    final inStock = widget.product.variants.where((v) => v.isActive && v.stockQuantity > 0).toList();
    if (inStock.isNotEmpty) {
      _selectedVariant = inStock.first;
    } else if (widget.product.variants.isNotEmpty) {
      _selectedVariant = widget.product.variants.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final variants = p.variants.where((v) => v.isActive).toList();
    final selected = _selectedVariant;
    final maxStock = selected?.stockQuantity ?? 0;
    final unitPrice = selected?.priceOverride ?? p.price;

    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        width: 560,
        constraints: const BoxConstraints(maxHeight: 620),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product Header
            Row(
              children: [
                ProductImageWidget(
                  imagePath: p.imagePath,
                  category: p.category,
                  width: 68,
                  height: 68,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: AppTheme.titleStyle(size: 17)),
                      const SizedBox(height: 3),
                      Text(
                        '${p.gender ?? 'Unisex'} • ${p.category}${p.brand != null ? ' • ${p.brand}' : ''}',
                        style: AppTheme.subtitleStyle(size: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.currency} ${unitPrice.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 14),

            Text(
              'Select Size & Color Combination',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: ListView.separated(
                itemCount: variants.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final v = variants[index];
                  final isSelected = selected?.id == v.id;
                  final isOut = v.stockQuantity <= 0;
                  final isLow = !isOut && v.stockQuantity <= v.lowStockThreshold;
                  final colorHex = v.colorHex ?? FashionDefaults.resolveColorHex(v.color);
                  final swatch = FashionAssets.parseHexColor(colorHex);

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: isOut
                          ? null
                          : () {
                              setState(() {
                                _selectedVariant = v;
                                if (_quantity > v.stockQuantity) {
                                  _quantity = v.stockQuantity > 0 ? v.stockQuantity : 1;
                                }
                              });
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primarySoft
                              : isOut
                                  ? AppColors.canvas
                                  : AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBright
                                : AppColors.border,
                            width: isSelected ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Size badge
                            Container(
                              width: 44,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.sidebar : AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                v.size,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Color swatch & info
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: swatch,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.borderStrong),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    v.color,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isOut ? AppColors.textMuted : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (v.sku != null || v.barcode != null)
                                    Text(
                                      [v.sku, v.barcode].whereType<String>().join(' • '),
                                      style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
                                    ),
                                ],
                              ),
                            ),
                            // Stock pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isOut
                                    ? AppColors.errorSoft
                                    : isLow
                                        ? AppColors.warningSoft
                                        : AppColors.successSoft,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isOut
                                      ? AppColors.errorBorder
                                      : isLow
                                          ? AppColors.warningBorder
                                          : AppColors.successBorder,
                                ),
                              ),
                              child: Text(
                                isOut ? 'OUT OF STOCK' : '${v.stockQuantity} in stock',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isOut
                                      ? AppColors.error
                                      : isLow
                                          ? AppColors.warning
                                          : AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Quantity & Add Button Footer
            Row(
              children: [
                Text('Qty:', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                        icon: const Icon(Icons.remove, size: 16),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '$_quantity',
                          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: (selected != null && _quantity < maxStock)
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add, size: 16),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: (selected == null || maxStock <= 0)
                      ? null
                      : () => Navigator.pop(context, (variant: selected, quantity: _quantity)),
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(
                    selected == null || maxStock <= 0
                        ? 'OUT OF STOCK'
                        : 'ADD TO CART (${widget.currency} ${(unitPrice * _quantity).toStringAsFixed(0)})',
                  ),
                  style: AppTheme.successButtonStyle(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

