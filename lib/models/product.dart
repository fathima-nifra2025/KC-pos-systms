import 'product_variant.dart';

class Product {
  final String id;
  final String name;
  final String category;
  final String? brand;
  final String? size;
  final String? color;
  final double price;
  final double cost;
  final int stockQuantity;
  final String? barcode;
  final String? iconName;
  final String? supplierId;
  final String? sku;
  final String? gender;
  final String? material;
  final double discount;
  final int lowStockThreshold;
  final bool isActive;
  final String? description;
  final String? imagePath;
  final String createdAt;
  final String updatedAt;
  final List<ProductVariant> variants;

  Product({
    required this.id,
    required this.name,
    required this.category,
    this.brand,
    this.size,
    this.color,
    required this.price,
    required this.cost,
    required this.stockQuantity,
    this.barcode,
    this.iconName,
    this.supplierId,
    this.sku,
    this.gender,
    this.material,
    this.discount = 0.0,
    this.lowStockThreshold = 5,
    this.isActive = true,
    this.description,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
    this.variants = const [],
  });

  bool get hasVariants => variants.isNotEmpty;

  int get effectiveStock =>
      variants.isNotEmpty ? variants.fold(0, (sum, v) => sum + v.stockQuantity) : stockQuantity;

  List<String> get availableSizes {
    if (variants.isNotEmpty) {
      return variants.map((v) => v.size).toSet().toList();
    }
    if (size != null && size!.trim().isNotEmpty) {
      return size!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  List<String> get availableColors {
    if (variants.isNotEmpty) {
      return variants.map((v) => v.color).toSet().toList();
    }
    if (color != null && color!.trim().isNotEmpty) {
      return color!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  factory Product.fromMap(Map<String, dynamic> map, {List<ProductVariant> variants = const []}) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      brand: map['brand'] as String?,
      size: map['size'] as String?,
      color: map['color'] as String?,
      price: (map['price'] as num).toDouble(),
      cost: (map['cost'] as num).toDouble(),
      stockQuantity: (map['stockQuantity'] as num).toInt(),
      barcode: map['barcode'] as String?,
      iconName: map['iconName'] as String?,
      supplierId: map['supplierId'] as String?,
      sku: map['sku'] as String?,
      gender: map['gender'] as String?,
      material: map['material'] as String?,
      discount: map['discount'] != null ? (map['discount'] as num).toDouble() : 0.0,
      lowStockThreshold: map['lowStockThreshold'] != null ? (map['lowStockThreshold'] as num).toInt() : 5,
      isActive: map['isActive'] != null ? (map['isActive'] == 1 || map['isActive'] == true) : true,
      description: map['description'] as String?,
      imagePath: map['imagePath'] as String?,
      createdAt: map['createdAt'] as String,
      updatedAt: map['updatedAt'] as String? ?? map['createdAt'] as String,
      variants: variants,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'brand': brand,
      'size': size,
      'color': color,
      'price': price,
      'cost': cost,
      'stockQuantity': stockQuantity,
      'barcode': barcode,
      'iconName': iconName,
      'supplierId': supplierId,
      'sku': sku,
      'gender': gender,
      'material': material,
      'discount': discount,
      'lowStockThreshold': lowStockThreshold,
      'isActive': isActive ? 1 : 0,
      'description': description,
      'imagePath': imagePath,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? category,
    String? brand,
    String? size,
    String? color,
    double? price,
    double? cost,
    int? stockQuantity,
    String? barcode,
    String? iconName,
    String? supplierId,
    String? sku,
    String? gender,
    String? material,
    double? discount,
    int? lowStockThreshold,
    bool? isActive,
    String? description,
    String? imagePath,
    String? createdAt,
    String? updatedAt,
    List<ProductVariant>? variants,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      size: size ?? this.size,
      color: color ?? this.color,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      barcode: barcode ?? this.barcode,
      iconName: iconName ?? this.iconName,
      supplierId: supplierId ?? this.supplierId,
      sku: sku ?? this.sku,
      gender: gender ?? this.gender,
      material: material ?? this.material,
      discount: discount ?? this.discount,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      variants: variants ?? this.variants,
    );
  }
}
