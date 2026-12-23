class StockMovement {
  final String id;
  final String productId;
  final String? variantId;
  final String movementType;
  final int quantity;
  final String? referenceId;
  final String? note;
  final String timestamp;

  StockMovement({
    required this.id,
    required this.productId,
    this.variantId,
    required this.movementType,
    required this.quantity,
    this.referenceId,
    this.note,
    required this.timestamp,
  });

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: map['id'] as String,
      productId: map['productId'] as String,
      variantId: map['variantId'] as String?,
      movementType: map['movementType'] as String,
      quantity: (map['quantity'] as num).toInt(),
      referenceId: map['referenceId'] as String?,
      note: map['note'] as String?,
      timestamp: map['timestamp'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'variantId': variantId,
      'movementType': movementType,
      'quantity': quantity,
      'referenceId': referenceId,
      'note': note,
      'timestamp': timestamp,
    };
  }

  StockMovement copyWith({
    String? id,
    String? productId,
    String? variantId,
    String? movementType,
    int? quantity,
    String? referenceId,
    String? note,
    String? timestamp,
  }) {
    return StockMovement(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      variantId: variantId ?? this.variantId,
      movementType: movementType ?? this.movementType,
      quantity: quantity ?? this.quantity,
      referenceId: referenceId ?? this.referenceId,
      note: note ?? this.note,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
