import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';

class ProductImageWidget extends StatelessWidget {
  final String? imagePath;
  final String category;
  final String? productName;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;
  final bool showPlaceholderLabel;

  const ProductImageWidget({
    super.key,
    required this.imagePath,
    required this.category,
    this.productName,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.fit = BoxFit.cover,
    this.showPlaceholderLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (imagePath != null && imagePath!.trim().isNotEmpty) {
      final path = imagePath!.trim();
      if (FashionAssets.isAssetUri(path)) {
        child = Image.asset(
          FashionAssets.stripAssetPrefix(path),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else if (File(path).existsSync()) {
        child = Image.file(
          File(path),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else {
        child = _buildPlaceholder();
      }
    } else {
      child = _buildPlaceholder();
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        width: width,
        height: height,
        color: AppColors.background,
        child: child,
      ),
    );
  }

  Widget _buildPlaceholder() {
    final iconSize = (width != null && width! <= 56) ? 22.0 : 34.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: borderRadius,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getCategoryIcon(category),
              size: iconSize,
              color: AppColors.textMuted,
            ),
            if (showPlaceholderLabel) ...[
              const SizedBox(height: 6),
              Text(
                'No Image',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static IconData _getCategoryIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('abaya') || cat.contains('dress') || cat.contains('saree')) {
      return Icons.woman_outlined;
    }
    if (cat.contains('hijab') || cat.contains('scarf')) return Icons.style_outlined;
    if (cat.contains('shirt') || cat.contains('top') || cat.contains('t-shirt') || cat.contains('jacket')) {
      return Icons.checkroom_outlined;
    }
    if (cat.contains('jean') || cat.contains('trouser') || cat.contains('skirt')) {
      return Icons.accessibility_new_outlined;
    }
    if (cat.contains('bag')) return Icons.shopping_bag_outlined;
    if (cat.contains('shoe') || cat.contains('footwear')) return Icons.snowshoeing_outlined;
    if (cat.contains('kid')) return Icons.child_care_outlined;
    if (cat.contains('accessor')) return Icons.watch_outlined;
    return Icons.checkroom_outlined;
  }
}

