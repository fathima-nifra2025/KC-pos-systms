import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class FashionImagePreset {
  final String label;
  final String category;
  final String assetUri;

  const FashionImagePreset({
    required this.label,
    required this.category,
    required this.assetUri,
  });

  String get assetPath => assetUri.replaceFirst('asset:', '');
}

class FashionAssets {
  static const String assetPrefix = 'asset:';

  static const List<FashionImagePreset> presets = [
    FashionImagePreset(
      label: 'Black Dubai Abaya',
      category: 'Abayas',
      assetUri: 'asset:assets/images/products/abaya_black.jpg',
    ),
    FashionImagePreset(
      label: 'Floral Maxi Dress',
      category: 'Dresses',
      assetUri: 'asset:assets/images/products/dress_floral.jpg',
    ),
    FashionImagePreset(
      label: 'Pleated Chiffon Hijab',
      category: 'Hijabs',
      assetUri: 'asset:assets/images/products/hijab_rose.jpg',
    ),
    FashionImagePreset(
      label: 'Pure Linen Shirt',
      category: 'Shirts',
      assetUri: 'asset:assets/images/products/shirt_linen.jpg',
    ),
    FashionImagePreset(
      label: 'Casual Chino Trousers',
      category: 'Trousers',
      assetUri: 'asset:assets/images/products/trousers_chino.jpg',
    ),
    FashionImagePreset(
      label: 'Navy Pleated Skirt',
      category: 'Skirts',
      assetUri: 'asset:assets/images/products/skirt_pleated.jpg',
    ),
    FashionImagePreset(
      label: 'Structured Leather Tote Bag',
      category: 'Bags',
      assetUri: 'asset:assets/images/products/bag_tote.jpg',
    ),
    FashionImagePreset(
      label: 'Minimalist Leather Sneakers',
      category: 'Footwear',
      assetUri: 'asset:assets/images/products/shoes_sneakers.jpg',
    ),
    FashionImagePreset(
      label: 'Luxury Fashion Accessories',
      category: 'Accessories',
      assetUri: 'asset:assets/images/products/accessories_set.jpg',
    ),
    FashionImagePreset(
      label: 'Slim Denim Jeans',
      category: 'Jeans',
      assetUri: 'asset:assets/images/products/jeans_indigo.jpg',
    ),
    FashionImagePreset(
      label: "Kids' Party Frock",
      category: "Kids' Wear",
      assetUri: 'asset:assets/images/products/kids_frock.jpg',
    ),
    FashionImagePreset(
      label: 'Tailored Navy Blazer',
      category: 'Jackets',
      assetUri: 'asset:assets/images/products/jacket_blazer.jpg',
    ),
    FashionImagePreset(
      label: 'Embroidered Cotton Kurta',
      category: 'Tops',
      assetUri: 'asset:assets/images/products/top_kurta.jpg',
    ),
    FashionImagePreset(
      label: 'Graphic Crewneck T-Shirt',
      category: 'T-Shirts',
      assetUri: 'asset:assets/images/products/tshirt_charcoal.jpg',
    ),
  ];

  static bool isAssetUri(String? path) => path != null && path.startsWith(assetPrefix);

  static String stripAssetPrefix(String uri) => uri.replaceFirst(assetPrefix, '');

  /// Copies an uploaded local image into the app's persistent product_images folder
  /// so product photos never break if the original source file is moved.
  static Future<String> saveUploadedImageLocally(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return sourcePath;

    final supportDir = await getApplicationSupportDirectory();
    final imagesDir = Directory(p.join(supportDir.path, 'product_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final destPath = p.join(imagesDir.path, 'img_${DateTime.now().millisecondsSinceEpoch}$ext');
    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Parses hex strings like '#2563EB' cleanly into a Color.
  static Color parseHexColor(String? hex, {Color fallback = const Color(0xFF64748B)}) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    var clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return fallback;
    return Color(value);
  }
}

