class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final String? variantId;
  final String productName;
  final double unitPrice;
  final double costPrice;
  final int quantity;
  final double subtotal;
  final String? sku;
  final String? size;
  final String? color;
  final double discount;

  SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    this.variantId,
    required this.productName,
    required this.unitPrice,
    required this.costPrice,
    required this.quantity,
    required this.subtotal,
    this.sku,
    this.size,
    this.color,
    this.discount = 0.0,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'] as String,
      saleId: map['saleId'] as String,
      productId: map['productId'] as String,
      variantId: map['variantId'] as String?,
      productName: map['productName'] as String,
      unitPrice: (map['unitPrice'] as num).toDouble(),
      costPrice: map['costPrice'] != null ? (map['costPrice'] as num).toDouble() : 0.0,
      quantity: (map['quantity'] as num).toInt(),
      subtotal: (map['subtotal'] as num).toDouble(),
      sku: map['sku'] as String?,
      size: map['size'] as String?,
      color: map['color'] as String?,
      discount: map['discount'] != null ? (map['discount'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'saleId': saleId,
      'productId': productId,
      'variantId': variantId,
      'productName': productName,
      'unitPrice': unitPrice,
      'costPrice': costPrice,
      'quantity': quantity,
      'subtotal': subtotal,
      'sku': sku,
      'size': size,
      'color': color,
      'discount': discount,
    };
  }

  SaleItem copyWith({
    String? id,
    String? saleId,
    String? productId,
    String? variantId,
    String? productName,
    double? unitPrice,
    double? costPrice,
    int? quantity,
    double? subtotal,
    String? sku,
    String? size,
    String? color,
    double? discount,
  }) {
    return SaleItem(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      variantId: variantId ?? this.variantId,
      productName: productName ?? this.productName,
      unitPrice: unitPrice ?? this.unitPrice,
      costPrice: costPrice ?? this.costPrice,
      quantity: quantity ?? this.quantity,
      subtotal: subtotal ?? this.subtotal,
      sku: sku ?? this.sku,
      size: size ?? this.size,
      color: color ?? this.color,
      discount: discount ?? this.discount,
    );
  }
}
