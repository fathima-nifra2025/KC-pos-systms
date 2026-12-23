import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/product.dart';
import '../models/store_attributes.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import 'product_image.dart';

class PosProductCard extends StatelessWidget {
  final Product product;
  final String currency;
  final VoidCallback onAddToCart;

  const PosProductCard({
    super.key,
    required this.product,
    this.currency = 'LKR',
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final stock = product.effectiveStock;
    final isOutOfStock = stock <= 0;
    final isLowStock = !isOutOfStock && stock <= product.lowStockThreshold;
    final sizes = product.availableSizes;
    final colors = product.variants.isNotEmpty
        ? product.variants.map((v) => v.colorHex ?? FashionDefaults.resolveColorHex(v.color)).toSet().toList()
        : (product.color != null ? [FashionDefaults.resolveColorHex(product.color)] : <String>[]);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: isOutOfStock ? null : onAddToCart,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: AppTheme.cardDecoration(
            color: AppColors.cardWhite,
            borderColor: isOutOfStock ? AppColors.errorBorder : AppColors.border,
            radius: 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Product Photo Area
              Expanded(
                flex: 11,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImageWidget(
                      imagePath: product.imagePath,
                      category: product.category,
                      productName: product.name,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                    ),
                    // Top-left department pill
                    if (product.gender != null && product.gender!.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.sidebar.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.gender!.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    // Top-right stock badge
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: isOutOfStock
                              ? AppColors.error
                              : isLowStock
                                  ? AppColors.warning
                                  : AppColors.success,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isOutOfStock ? 'OUT' : '$stock left',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    // Bottom-left color swatches
                    if (colors.isNotEmpty)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: colors.take(4).map((hex) {
                              final c = FashionAssets.parseHexColor(hex);
                              return Container(
                                width: 10,
                                height: 10,
                                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.borderStrong, width: 0.7),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Product Info Area
              Expanded(
                flex: 8,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isOutOfStock ? AppColors.textMuted : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (sizes.isNotEmpty)
                            Text(
                              sizes.take(5).join(' · ') + (sizes.length > 5 ? ' +' : ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            )
                          else
                            Text(
                              product.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '$currency ${product.price.toStringAsFixed(0)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: isOutOfStock ? AppColors.surfaceMuted : AppColors.sidebar,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              product.hasVariants ? Icons.tune : Icons.add,
                              size: 14,
                              color: isOutOfStock ? AppColors.textMuted : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
