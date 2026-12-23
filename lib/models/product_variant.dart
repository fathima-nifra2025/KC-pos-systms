class ProductVariant {
  final String id;
  final String productId;
  final String size;
  final String color;
  final String? colorHex;
  final String? sku;
  final String? barcode;
  final int stockQuantity;
  final double? priceOverride;
  final double? costOverride;
  final int lowStockThreshold;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const ProductVariant({
    required this.id,
    required this.productId,
    required this.size,
    required this.color,
    this.colorHex,
    this.sku,
    this.barcode,
    required this.stockQuantity,
    this.priceOverride,
    this.costOverride,
    this.lowStockThreshold = 5,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  String get displayLabel => '$size • $color';

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: map['id'] as String,
      productId: map['productId'] as String,
      size: map['size'] as String,
      color: map['color'] as String,
      colorHex: map['colorHex'] as String?,
      sku: map['sku'] as String?,
      barcode: map['barcode'] as String?,
      stockQuantity: (map['stockQuantity'] as num? ?? 0).toInt(),
      priceOverride: map['priceOverride'] != null ? (map['priceOverride'] as num).toDouble() : null,
      costOverride: map['costOverride'] != null ? (map['costOverride'] as num).toDouble() : null,
      lowStockThreshold: (map['lowStockThreshold'] as num? ?? 5).toInt(),
      isActive: map['isActive'] == null || map['isActive'] == 1 || map['isActive'] == true,
      createdAt: map['createdAt'] as String,
      updatedAt: map['updatedAt'] as String? ?? map['createdAt'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'size': size,
      'color': color,
      'colorHex': colorHex,
      'sku': sku,
      'barcode': barcode,
      'stockQuantity': stockQuantity,
      'priceOverride': priceOverride,
      'costOverride': costOverride,
      'lowStockThreshold': lowStockThreshold,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  ProductVariant copyWith({
    String? id,
    String? productId,
    String? size,
    String? color,
    String? colorHex,
    String? sku,
    String? barcode,
    int? stockQuantity,
    double? priceOverride,
    double? costOverride,
    int? lowStockThreshold,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      size: size ?? this.size,
      color: color ?? this.color,
      colorHex: colorHex ?? this.colorHex,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      priceOverride: priceOverride ?? this.priceOverride,
      costOverride: costOverride ?? this.costOverride,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

